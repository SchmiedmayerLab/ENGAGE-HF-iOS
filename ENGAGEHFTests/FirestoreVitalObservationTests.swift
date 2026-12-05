//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@testable import ENGAGEHF
import HealthKit
import ModelsR4
import XCTest


final class FirestoreVitalObservationTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    func testWeightKeepsDocumentIdentityUnitsAndScaleDetails() throws {
        let device = HKDevice(
            name: "Study scale",
            manufacturer: "OMRON",
            model: "Scale",
            hardwareVersion: nil,
            firmwareVersion: "1.2",
            softwareVersion: nil,
            localIdentifier: nil,
            udiDeviceIdentifier: "study-device-udi"
        )
        let sample = HKQuantitySample(
            type: HKQuantityType(.bodyMass),
            quantity: HKQuantity(unit: .pound(), doubleValue: 180),
            start: date,
            end: date,
            device: device,
            metadata: [HKMetadataKeyTimeZone: "America/Los_Angeles"]
        )
        let observation = try FirestoreVitalObservation.make(from: sample)
        XCTAssertEqual(observation.id?.value?.string, sample.uuid.uuidString)
        XCTAssertEqual(observation.identifier?.first?.value?.value?.string, sample.uuid.uuidString)
        XCTAssertEqual(observation.code.coding?.first?.code?.value?.string, "29463-7")
        XCTAssertEqual(observation.code.coding?.compactMap { $0.display?.value?.string }, ["Body weight", "Body weight", "Body Mass"])
        XCTAssertEqual(observation.getEffectiveDate()?.start, date)
        XCTAssertNotNil(observation.issued)
        guard case .quantity(let value) = observation.value else {
            XCTFail("Missing weight quantity")
            return
        }
        XCTAssertEqual(value.unit?.value?.string, "kg")
        XCTAssertEqual(value.code?.value?.string, "kg")
        let projected = try FHIRObservationToHKSampleConverter.convertToHKQuantitySample(observation)
        XCTAssertEqual(projected.quantity.doubleValue(for: .pound()), 180, accuracy: 0.0001)
        XCTAssertEqual(projected.metadata?[HKMetadataKeyExternalUUID] as? String, sample.uuid.uuidString)
        let extensions = try XCTUnwrap(observation.extension).flatMap { $0.extension ?? [] }
        let fields = Dictionary(uniqueKeysWithValues: extensions.compactMap { item -> (String, String)? in
            guard let url = item.url.value?.url.absoluteString, case .string(let value) = item.value, let text = value.value?.string else {
                return nil
            }
            return (url, text)
        })
        XCTAssertEqual(fields["https://bdh.stanford.edu/fhir/defs/sourceDevice/UDIDeviceIdentifier"], "study-device-udi")
        XCTAssertEqual(fields["https://bdh.stanford.edu/fhir/defs/sourceDevice/manufacturer"], "OMRON")
        XCTAssertEqual(fields["https://bdh.stanford.edu/fhir/defs/sourceDevice/firmwareVersion"], "1.2")
        XCTAssertEqual(fields["https://bdh.stanford.edu/fhir/defs/metadata/\(HKMetadataKeyTimeZone)"], "America/Los_Angeles")
    }

    func testPressureUsesDistinctSystolicAndDiastolicComponents() throws {
        let unit = HKUnit.millimeterOfMercury()
        func reading(_ type: HKQuantityTypeIdentifier, _ value: Double) -> HKQuantitySample {
            HKQuantitySample(type: HKQuantityType(type), quantity: HKQuantity(unit: unit, doubleValue: value), start: date, end: date)
        }
        let sample = HKCorrelation(type: HKCorrelationType(.bloodPressure), start: date, end: date, objects: [
            reading(.bloodPressureDiastolic, 78), reading(.bloodPressureSystolic, 121)
        ])
        let observation = try FirestoreVitalObservation.make(from: sample)
        XCTAssertTrue(observation.code.containsCoding(code: "85354-9", system: FHIRSystem.loinc))
        let components = try XCTUnwrap(observation.component)
        XCTAssertEqual(components.compactMap { $0.code.coding?.first?.code?.value?.string }, ["8480-6", "8462-4"])
        XCTAssertEqual(components.map { component in component.code.coding?.compactMap { $0.display?.value?.string } ?? [] }, [
            ["Systolic blood pressure", "Systolic blood pressure", "Blood Pressure (Systolic)"],
            ["Diastolic blood pressure", "Diastolic blood pressure", "Blood Pressure (Diastolic)"]
        ])
        let projected = try FHIRObservationToHKSampleConverter.convertToHKCorrelation(observation)
        for (type, expected) in [(HKQuantityTypeIdentifier.bloodPressureSystolic, 121.0), (.bloodPressureDiastolic, 78.0)] {
            let reading = try XCTUnwrap(projected.objects(for: HKQuantityType(type)).first as? HKQuantitySample)
            XCTAssertEqual(reading.quantity.doubleValue(for: unit), expected)
        }
    }

    func testUnsupportedQuantityIsRejected() {
        let height = HKQuantitySample(type: HKQuantityType(.height), quantity: HKQuantity(unit: .meter(), doubleValue: 1.8), start: date, end: date)
        XCTAssertThrowsError(try FirestoreVitalObservation.make(from: height))
    }

    func testHeartRatePreservesPeriodAndRateUnits() throws {
        let unit = HKUnit.count().unitDivided(by: .minute())
        let sample = HKQuantitySample(
            type: HKQuantityType(.heartRate),
            quantity: HKQuantity(unit: unit, doubleValue: 68),
            start: date,
            end: date.addingTimeInterval(10)
        )
        let observation = try FirestoreVitalObservation.make(from: sample)
        guard case .quantity(let value) = observation.value else {
            XCTFail("Missing heart rate quantity")
            return
        }
        XCTAssertEqual(observation.code.coding?.compactMap { $0.display?.value?.string }, ["Heart rate", "Heart rate", "Heart Rate"])
        XCTAssertEqual(value.unit?.value?.string, "beats/minute")
        XCTAssertEqual(value.code?.value?.string, "/min")
        XCTAssertEqual(observation.getEffectiveDate()?.end, sample.endDate)
        let projected = try FHIRObservationToHKSampleConverter.convertToHKQuantitySample(observation)
        XCTAssertEqual(projected.quantity.doubleValue(for: unit), 68)
    }
}
