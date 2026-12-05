//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import GroveViews
import HealthKit
import SwiftUI


struct VitalsGraphSection: View {
    var vitalsType: VitalsType
    
    @Environment(VitalsManager.self) private var vitalsManager
    @Binding var granularity: DateGranularity
    var present: ((HeartHealthChartSheet) -> Void)?
    
    
    private var dateRange: ClosedRange<Date> {
        granularity.getDateRange(endDate: .now)
    }
    
    private var graphData: [HKSample] {
        let unfilteredData: [HKSample] = switch vitalsType {
        case .weight: vitalsManager.weightHistory
        case .heartRate: vitalsManager.heartRateHistory
        case .bloodPressure: vitalsManager.bloodPressureHistory
        }
        
        return unfilteredData.filter { dateRange.contains($0.startDate) }
    }
    
    
    var body: some View {
        HeartHealthChart(
            selection: vitalsType.graphType,
            quantityName: vitalsType.description,
            explanation: vitalsType.localizedExplanation,
            present: present,
            plot: {
                let data = graphData
                HKSampleGraph(
                    data: data,
                    dateRange: dateRange,
                    dateResolution: granularity.defaultDateUnit,
                    targetValue: vitalsType == .weight ? vitalsManager.latestDryWeight : nil
                )
#if DEBUG
                    .disabled(FeatureFlags.setupTestEnvironment)
#else
                    .disabled(data.isEmpty)
#endif
            },
            header: {
                HStack {
                    Text(vitalsType.description)
                        .font(.title3.bold())
                    Spacer()
                    ResolutionPicker(selection: $granularity)
                }
            }
        )
    }
}


#Preview {
    @Previewable @State var granularity = DateGranularity.daily
    VitalsGraphSection(vitalsType: .weight, granularity: $granularity)
        .previewWith(standard: ENGAGEHFStandard()) {
            VitalsManager()
        }
}
