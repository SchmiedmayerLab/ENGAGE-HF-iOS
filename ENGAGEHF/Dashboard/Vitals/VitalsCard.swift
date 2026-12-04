//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import HealthKit
import SwiftUI


struct VitalsCard: View {
    /// Names the measurement and identifies its value to assistive technologies.
    let type: String
    /// Passed in whole rather than composed around ``type`` so each language can phrase the sentence.
    let emptyStateDescription: LocalizedStringKey
    let units: String
    let measurement: (value: String, date: String)?
    
    @ScaledMetric var measurementTextSize: CGFloat = 40
    private let cardHeight: CGFloat = 80
    
    
    var body: some View {
        StudyApplicationListCard {
            VStack(alignment: .center, spacing: 7) {
                Text(LocalizedStringKey(type))
                    .font(.subheadline.weight(.semibold))
                    // The measurement's own label already names the type.
                    .accessibilityHidden(measurement != nil)
                if let measurement {
                    DisplayMeasurement(
                        quantity: measurement.value,
                        units: units,
                        type: type,
                        quantityTextSize: measurementTextSize
                    )
                    Text(measurement.date)
                        .font(.caption)
                        .foregroundStyle(Color.secondary)
                        .accessibilityLabel("\(type) Date: \(measurement.date)")
                } else {
                    Text(emptyStateDescription)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
            }
                .frame(maxWidth: .infinity, minHeight: cardHeight, maxHeight: .infinity)
        }
    }
}


#Preview("Weight") {
    let dummyWeight = HKQuantitySample(
        type: HKQuantityType(.bodyMass),
        quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: Double(70)),
        start: .now,
        end: .now
    )
    
    return VitalsCard(
        type: "Weight",
        emptyStateDescription: "No recent weight measurement available",
        units: "kg",
        measurement: (
            value: "\(dummyWeight.quantity.doubleValue(for: .gramUnit(with: .kilo)))",
            date: dummyWeight.startDate.formatted(date: .numeric, time: .shortened)
        )
    )
}

#Preview("Heart Rate") {
    let dummyHR = HKQuantitySample(
        type: HKQuantityType(.heartRate),
        quantity: HKQuantity(unit: .count().unitDivided(by: .minute()), doubleValue: Double(60)),
        start: .now,
        end: .now
    )
    
    return VitalsCard(
        type: "Heart Rate",
        emptyStateDescription: "No recent heart rate measurement available",
        units: "BPM",
        measurement: (
            value: "\(Int(dummyHR.quantity.doubleValue(for: .count().unitDivided(by: .minute()))))",
            date: dummyHR.startDate.formatted(date: .numeric, time: .shortened)
        )
    )
}

#Preview("Blood Pressure") {
    let diastolic = HKQuantity(unit: .millimeterOfMercury(), doubleValue: Double(120))
    let systolic = HKQuantity(unit: .millimeterOfMercury(), doubleValue: Double(70))
    
    let dummyDiastolic = HKQuantitySample(
        type: HKQuantityType(.bloodPressureDiastolic),
        quantity: diastolic,
        start: .now,
        end: .now
    )
    let dummySystolic = HKQuantitySample(
        type: HKQuantityType(.bloodPressureSystolic),
        quantity: systolic,
        start: .now,
        end: .now
    )
    
    return VitalsCard(
        type: "Blood Pressure",
        emptyStateDescription: "No recent blood pressure measurement available",
        units: "mmHg",
        measurement: (
            value: "\(Int(dummySystolic.quantity.doubleValue(for: .millimeterOfMercury())))/\(Int(dummyDiastolic.quantity.doubleValue(for: .millimeterOfMercury())))",
            date: dummyDiastolic.startDate.formatted(date: .numeric, time: .shortened)
        )
    )
}

#Preview("None") {
    VitalsCard(type: "Weight", emptyStateDescription: "No recent weight measurement available", units: "lb", measurement: nil)
}
