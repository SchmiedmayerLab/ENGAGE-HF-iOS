//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Charts
import SwiftUI


extension VitalsGraph {
    struct VitalsGraphContent: View {
        let viewModel: ViewModel
        let targetValue: SeriesTarget?

        @Environment(\.isHeartHealthOverview) private var isOverview

        private let intervalSummaryHeight: CGFloat = 70
        
        
        var body: some View {
            if isOverview {
                VStack(alignment: .leading, spacing: 8) {
                    if let selection = viewModel.selection {
                        intervalSummary(for: selection)
                    } else {
                        header
                    }
                    chart
                }
            } else {
                chart
                    .padding(.top, intervalSummaryHeight + 4)
                    .overlay(alignment: .topLeading) {
                        if viewModel.selection == nil {
                            header
                        }
                    }
            }
        }

        private var header: some View {
            GraphHeader(viewModel: viewModel, intervalSummaryHeight: intervalSummaryHeight)
        }

        private var chart: some View {
            Chart {
                if let selection = viewModel.selection {
                    summaryRuleMark(selection: selection)
                }
                
                ForEach(viewModel.aggregatedData) { series in
                    let label = KnownVitalsSeries(rawValue: series.seriesName)?.displayName ?? series.seriesName
                    ForEach(series.data) { point in
                        LineMark(
                            x: .value("Date", point.date, unit: viewModel.dateUnit),
                            y: .value("Score", point.value)
                        )
                            .foregroundStyle(by: .value("Series", label))
                        PointMark(
                            x: .value("Date", point.date, unit: viewModel.dateUnit),
                            y: .value("Score", point.value)
                        )
                            .foregroundStyle(by: .value("Series", label))
                    }
                }
                
                if let targetValue {
                    RuleMark(y: .value("Score", targetValue.value))
                        .foregroundStyle(by: .value("Series", targetValue.label))
                        .lineStyle(.init(lineWidth: 2, dash: [4, 4]))
                }
            }
                .accessibilityIdentifier("Vitals Graph")
                .frame(maxWidth: .infinity, idealHeight: 200)
        }
        
        
        private func summaryRuleMark(selection: SelectedInterval) -> some ChartContent {
            RuleMark(x: .value("Date", selection.interval.lowerBound, unit: viewModel.dateUnit))
                .foregroundStyle(Color(.lightGray).opacity(0.5))
                .annotation(
                    position: .top,
                    overflowResolution: .init(x: .fit, y: .disabled)
                ) {
                    if !isOverview {
                        intervalSummary(for: selection)
                    }
                }
                .accessibilityIdentifier("Interval Selected: \(selection.interval.formatted())")
        }

        private func intervalSummary(for selection: SelectedInterval) -> some View {
            IntervalSummary(
                quantity: viewModel.selectionFormatter(selection.points.map { ($0.series, $0.value) }),
                interval: selection.interval,
                unit: viewModel.localizedUnitString,
                averaged: selection.points.contains(where: { $0.count > 1 }),
                idealHeight: intervalSummaryHeight,
                accessibilityLabel: "Interval Summary"
            )
        }
    }
}
