//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct VitalsList: View {
    let vitalSelection: GraphSelection
    @Binding var symptomsType: SymptomsType
    @Binding var granularity: DateGranularity
    var showsChart = true
    
    
    var body: some View {
        List {
            switch vitalSelection {
            case .symptoms: SymptomsContentView(symptomsType: $symptomsType, showsChart: showsChart)
            case .weight: VitalsContentView(vitalsType: .weight, granularity: $granularity, showsChart: showsChart)
            case .heartRate: VitalsContentView(vitalsType: .heartRate, granularity: $granularity, showsChart: showsChart)
            case .bloodPressure: VitalsContentView(vitalsType: .bloodPressure, granularity: $granularity, showsChart: showsChart)
            }
        }
            .listStyle(.insetGrouped)
            .headerProminence(.increased)
            .systemTrailingMarginBesideRail()
    }
}


#Preview {
    @Previewable @State var symptomsType = SymptomsType.overall
    @Previewable @State var granularity = DateGranularity.daily
    VitalsList(vitalSelection: .symptoms, symptomsType: $symptomsType, granularity: $granularity)
        .previewWith(standard: ENGAGEHFStandard()) {
            VitalsManager()
        }
}
