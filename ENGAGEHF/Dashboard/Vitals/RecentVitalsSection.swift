//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
@_spi(TestingSupport) import GroveDevices
import HealthKit
import SwiftUI


struct RecentVitalsSection: View {
    @Environment(NavigationManager.self) private var navigationManager
    @Environment(VitalsManager.self) private var vitalsManager
    @Environment(HealthMeasurements.self) private var measurements
    @ScaledMetric(relativeTo: .largeTitle) private var maxTileHeight: CGFloat = 260

    /// Arranges the cards as square tiles in this many columns instead of the compact stack.
    var tileColumns: Int?

    
    private var massUnits: HKUnit {
        switch Locale.current.measurementSystem {
        case .us:
            HKUnit.pound()
        default:
            HKUnit.gramUnit(with: .kilo)
        }
    }
    
    private var weightMeasurement: (value: String, date: String)? {
        guard let measurement = vitalsManager.latestWeight else {
            return nil
        }
        
        return (
            String(format: "%.1f", measurement.quantity.doubleValue(for: massUnits)),
            measurement.startDate.formatted(date: .numeric, time: .shortened)
        )
    }
    
    private var heartRateMeasurement: (value: String, date: String)? {
        guard let measurement = vitalsManager.latestHeartRate else {
            return nil
        }
        
        return (
            Int(measurement.quantity.doubleValue(for: .count().unitDivided(by: .minute()))).description,
            measurement.startDate.formatted(date: .numeric, time: .shortened)
        )
    }
    
    private var bloodPressureMeasurement: (value: String, date: String)? {
        guard let measurement = vitalsManager.latestBloodPressure else {
            return nil
        }
        
        return (
            self.getBloodPressureDisplay(bloodPressureSample: measurement),
            measurement.startDate.formatted(date: .numeric, time: .shortened)
        )
    }
    
    
    var body: some View {
        Section(
            content: {
                if let tileColumns {
                    // Beside the messages the tiles stay square; alone in one row they are capped so they do not grow too tall.
                    VitalsTileLayout(columns: tileColumns, spacing: 12, maxTileHeight: tileColumns > 2 ? maxTileHeight : .infinity) {
                        weightCard
                        heartRateCard
                        bloodPressureCard
                    }
                } else {
                    VStack {
                        HStack {
                            weightCard
                            heartRateCard
                        }
                        bloodPressureCard
                    }
                }
            },
            header: {
                HStack {
                    Text("Recent Vitals")
                        .studyApplicationHeaderStyle()
                    Spacer()
                    if !measurements.pendingMeasurements.isEmpty {
                        Button("Review", systemImage: "heart.text.square") {
                            measurements.shouldPresentMeasurements = true
                        }
                    }
                }
            }
        )
    }

    private var weightCard: some View {
        VitalsCard(
            type: "Weight",
            emptyStateDescription: "No recent weight measurement available",
            units: massUnits.unitString,
            measurement: weightMeasurement
        )
        .onTapGesture {
            navigationManager.showVital(.weight)
        }
    }

    private var heartRateCard: some View {
        VitalsCard(
            type: "Heart Rate",
            emptyStateDescription: "No recent heart rate measurement available",
            units: "BPM",
            measurement: heartRateMeasurement
        )
        .onTapGesture {
            navigationManager.showVital(.heartRate)
        }
    }

    private var bloodPressureCard: some View {
        VitalsCard(
            type: "Blood Pressure",
            emptyStateDescription: "No recent blood pressure measurement available",
            units: "mmHg",
            measurement: bloodPressureMeasurement
        )
        .onTapGesture {
            navigationManager.showVital(.bloodPressure)
        }
    }
    
    
    private func getBloodPressureDisplay(bloodPressureSample: HKCorrelation) -> String {
        var bloodPressureQuantitySamples: [HKQuantitySample] {
            bloodPressureSample.objects
                .compactMap { sample in
                    sample as? HKQuantitySample
                }
        }
        
        var systolic: HKQuantitySample? {
            bloodPressureQuantitySamples
                .first(where: { $0.quantityType == HKQuantityType(.bloodPressureSystolic) })
        }
        var diastolic: HKQuantitySample? {
            bloodPressureQuantitySamples
                .first(where: { $0.quantityType == HKQuantityType(.bloodPressureDiastolic) })
        }
        
        guard let systolic, let diastolic else {
            return "ERROR"
        }
        
        return "\(Int(systolic.quantity.doubleValue(for: .millimeterOfMercury())))/\(Int(diastolic.quantity.doubleValue(for: .millimeterOfMercury())))"
    }
}


#Preview {
    RecentVitalsSection()
        .previewWith(standard: ENGAGEHFStandard()) {
            VitalsManager()
            HealthMeasurements(mock: [.weight(.mockWeighSample)])
        }
}
