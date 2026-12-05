//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import FHIRModelsExtensions
import Foundation
import HealthKit
import ModelsR4


/// The standalone R4 Observation stored in each participant's vital-sign collections.
enum FirestoreVitalObservation {
    enum ConversionError: Error {
        case unsupportedMeasurement
        case missingBloodPressureComponent
    }

    static func make(from sample: HKSample) throws -> Observation {
        var observation: Observation
        if let quantity = sample as? HKQuantitySample {
            let component = try component(from: quantity)
            guard case .quantity(let value) = component.value else { throw ConversionError.unsupportedMeasurement }
            observation = Observation(code: component.code, status: .init(.final))
            observation.value = .quantity(value)
        } else if let pressure = sample as? HKCorrelation, pressure.correlationType.identifier == HKCorrelationTypeIdentifier.bloodPressure.rawValue {
            observation = Observation(code: CodeableConcept(coding: [
                Coding(code: "35094-2", display: "Blood pressure panel", system: "http://loinc.org"),
                Coding(code: "85354-9", display: "Blood pressure panel with all children optional", system: "http://loinc.org")
            ]), status: .init(.final))
            let category = Coding(code: "vital-signs", display: "Vital Signs", system: "http://terminology.hl7.org/CodeSystem/observation-category")
            observation.category = [CodeableConcept(coding: [category])]
            observation.component = try [HKQuantityTypeIdentifier.bloodPressureSystolic, .bloodPressureDiastolic].map { identifier in
                let members = pressure.objects(for: HKQuantityType(identifier))
                guard members.count == 1, let member = members.first as? HKQuantitySample else {
                    throw ConversionError.missingBloodPressureComponent
                }
                return try component(from: member)
            }
        } else {
            throw ConversionError.unsupportedMeasurement
        }

        let identifier = FHIRPrimitive(FHIRString(sample.uuid.uuidString))
        observation.id = identifier
        observation.identifier = [Identifier(id: identifier, value: identifier)]
        let zone = (sample.metadata?[HKMetadataKeyTimeZone] as? String).flatMap(TimeZone.init(identifier:)) ?? .current
        try observation.setEffective(startDate: sample.startDate, endDate: sample.endDate, timeZone: zone)
        try observation.setIssued(on: .now)
        let provenance = try sample.vitalObservationExtensions()
        if !provenance.isEmpty {
            observation.extension = provenance
        }
        return observation
    }

    private static func component(from sample: HKQuantitySample) throws -> ObservationComponent {
        let unit: HKUnit
        let unitDisplay: String
        let unitCode: FHIRPrimitive<FHIRString>
        let loinc: FHIRPrimitive<FHIRString>
        let snomed: FHIRPrimitive<FHIRString>
        let title: FHIRPrimitive<FHIRString>
        let healthKitTitle: FHIRPrimitive<FHIRString>
        switch sample.quantityType.identifier {
        case HKQuantityTypeIdentifier.bodyMass.rawValue:
            (unit, unitDisplay, unitCode) = (.gramUnit(with: .kilo), "kg", "kg")
            (loinc, snomed, title) = ("29463-7", "27113001", "Body weight")
            healthKitTitle = "Body Mass"
        case HKQuantityTypeIdentifier.heartRate.rawValue:
            (unit, unitDisplay, unitCode) = (.count().unitDivided(by: .minute()), "beats/minute", "/min")
            (loinc, snomed, title) = ("8867-4", "364075005", "Heart rate")
            healthKitTitle = "Heart Rate"
        case HKQuantityTypeIdentifier.bloodPressureSystolic.rawValue:
            (unit, unitDisplay, unitCode) = (.millimeterOfMercury(), "mmHg", "mm[Hg]")
            (loinc, snomed, title) = ("8480-6", "271649006", "Systolic blood pressure")
            healthKitTitle = "Blood Pressure (Systolic)"
        case HKQuantityTypeIdentifier.bloodPressureDiastolic.rawValue:
            (unit, unitDisplay, unitCode) = (.millimeterOfMercury(), "mmHg", "mm[Hg]")
            (loinc, snomed, title) = ("8462-4", "271650006", "Diastolic blood pressure")
            healthKitTitle = "Blood Pressure (Diastolic)"
        default:
            throw ConversionError.unsupportedMeasurement
        }
        let code = CodeableConcept(coding: [
            Coding(code: loinc, display: title, system: "http://loinc.org"),
            Coding(code: snomed, display: title, system: "http://snomed.info/sct"),
            Coding(
                code: sample.quantityType.identifier.asFHIRStringPrimitive(),
                display: healthKitTitle,
                system: "http://developer.apple.com/documentation/healthkit"
            )
        ])
        let quantity = Quantity(
            code: unitCode,
            system: "http://unitsofmeasure.org",
            unit: unitDisplay.asFHIRStringPrimitive(),
            value: try sample.quantity.doubleValue(for: unit).asFHIRDecimalPrimitiveSafe()
        )
        return ObservationComponent(code: code, value: .quantity(quantity))
    }
}
