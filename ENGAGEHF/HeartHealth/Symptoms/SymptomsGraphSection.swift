//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Charts
import Grove
import GroveViews
import SwiftUI


struct SymptomsGraphSection: View {
    @Binding var symptomsType: SymptomsType
    var present: ((HeartHealthChartSheet) -> Void)?
    
    @Environment(VitalsManager.self) private var vitalsManager
    private let resolution: DateGranularity = .weekly
    
    
    private var dateRange: ClosedRange<Date> {
        resolution.getDateRange(endDate: .now)
    }
    
    private var graphData: [String: [VitalMeasurement]] {
        let ungroupedData = vitalsManager.symptomHistory
            .compactMap { score -> VitalMeasurement? in
                guard let value = score[keyPath: symptomsType.symptomScoreKeyMap] else {
                    return nil
                }
                
                return VitalMeasurement(
                    date: score.date,
                    value: value,
                    type: KnownVitalsSeries.symptomScore.rawValue
                )
            }
            .filter { dateRange.contains($0.date) }
        
        return Dictionary(grouping: ungroupedData) { $0.type }
    }
    
    private var options: VitalsGraphOptions {
        VitalsGraphOptions(
            dateRange: resolution.getDateRange(endDate: .now),
            valueRange: symptomsType == .dizziness ? 0...5 : 0...100,
            granularity: .day,
            localizedUnitString: symptomsType == .dizziness ? "" : "%",
            selectionFormatter: { [symptomsType] selected in
                switch symptomsType {
                case .overall, .physical, .social, .quality, .specific:
                    let matchingSeriesValue = selected.first(where: {
                        $0.0 == KnownVitalsSeries.symptomScore.rawValue
                    })?.1
                    return matchingSeriesValue?.asString(minimumFractionDigits: 0, maximumFractionDigits: 1) ??
                    String(localized: "No Data", comment: "No data available")
                case .dizziness:
                    let matchingSeriesValue = selected.first(where: {
                        $0.0 == KnownVitalsSeries.symptomScore.rawValue
                    })?.1
                    return matchingSeriesValue.flatMap {
                        SymptomScore.mapLocalizedDizzinessScore($0)?.localizedString()
                    } ?? String(localized: "No Data", comment: "No data available")
                }
            }
        )
    }
    
    
    var body: some View {
        HeartHealthChart(
            selection: .symptoms,
            quantityName: symptomsType.fullName,
            explanation: symptomsType.localizedExplanation,
            present: present,
            plot: {
                VitalsGraph(data: graphData, options: options)
                    .environment(\.customChartYAxis, symptomsType == .dizziness ? .dizzinessYAxisModifier : .percentageYAxisModifier )
#if DEBUG
                    .disabled(FeatureFlags.setupTestEnvironment)
#else
                    .disabled(vitalsManager.symptomHistory.isEmpty)
#endif
            },
            header: {
                if present != nil {
                    // The overview card has no surrounding picker for context, so it names the chart like the vital cards.
                    HStack {
                        Text("Symptom Score")
                            .font(.title3.bold())
                        Spacer()
                        Picker("Symptom Score Type", selection: $symptomsType) {
                            ForEach(SymptomsType.allCases) { type in
                                Text(type.description)
                            }
                        }
                        .padding(.horizontal, -12)
                    }
                } else {
                    SymptomsPicker(symptomsType: $symptomsType)
                        .padding(.vertical, 5)
                }
            }
        )
    }
}


#Preview {
    @Previewable @State var symptomsType = SymptomsType.overall
    SymptomsGraphSection(symptomsType: $symptomsType)
        .previewWith(standard: ENGAGEHFStandard()) {
            VitalsManager()
        }
}
