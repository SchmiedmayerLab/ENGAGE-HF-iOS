//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import GroveViews
import SwiftUI


struct SymptomsContentView: View {
    @Environment(VitalsManager.self) private var vitalsManager
    @Binding var symptomsType: SymptomsType
    var showsChart = true
    
    
    private var listDisplayData: [VitalListMeasurement] {
        vitalsManager.symptomHistory
            .map { score in
                VitalListMeasurement(
                    id: score.id,
                    value: score[keyPath: symptomsType.symptomScoreKeyMap].map {
                        if symptomsType == .dizziness {
                            SymptomScore.mapLocalizedDizzinessScore($0)?.localizedString() ??
                            String(localized: "No Data", comment: "No data available")
                        } else {
                            $0.asString(minimumFractionDigits: 0, maximumFractionDigits: 1)
                        }
                    },
                    date: score.date
                )
            }
            .sorted {
                $0.date > $1.date
            }
    }
    
    
    var body: some View {
        if showsChart {
            SymptomsGraphSection(symptomsType: $symptomsType)
        }
        DescriptionSection(
            localizedExplanation: symptomsType.localizedExplanation,
            quantityName: symptomsType.fullName
        )
        MeasurementListSection(
            data: listDisplayData,
            units: symptomsType == .dizziness ? nil : "%",
            type: .symptoms
        )
            .deleteDisabled(true)
    }
}


#Preview {
    @Previewable @State var symptomsType = SymptomsType.overall
    SymptomsContentView(symptomsType: $symptomsType)
        .previewWith(standard: ENGAGEHFStandard()) {
            VitalsManager()
        }
}
