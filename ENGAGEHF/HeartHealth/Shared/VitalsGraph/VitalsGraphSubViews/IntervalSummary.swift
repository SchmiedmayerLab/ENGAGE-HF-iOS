//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import GroveViews
import SwiftUI


struct IntervalSummary: View {
    let quantity: String
    let interval: Range<Date>
    let unit: String?
    let averaged: Bool
    let idealHeight: CGFloat
    let accessibilityLabel: String
    
    @Environment(\.isHeartHealthOverview) private var isOverview
    @ScaledMetric private var valueTextSize: CGFloat = 25.0
    
    
    private var displayInterval: String {
        interval.formatted(
            Date.IntervalFormatStyle()
                .day()
                .month(.abbreviated)
        )
    }
    
    
    var body: some View {
        if isOverview {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                if averaged {
                    Text("Average")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                measurement
                Spacer(minLength: 2)
                Text(displayInterval)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else {
            VStack(alignment: .leading) {
                if averaged {
                    Text("Average")
                        .font(.subheadline.bold())
                        .foregroundStyle(.secondary)
                }
                measurement
                Text(displayInterval)
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .frame(idealHeight: idealHeight)
        }
    }

    private var measurement: some View {
        DisplayMeasurement(
            quantity: quantity,
            units: unit,
            type: accessibilityLabel,
            quantityTextSize: valueTextSize
        )
    }
}


#Preview {
    IntervalSummary(
        quantity: "60.0",
        interval: Date()..<Date(),
        unit: "%",
        averaged: true,
        idealHeight: 60,
        accessibilityLabel: "Symptom Score"
    )
}
