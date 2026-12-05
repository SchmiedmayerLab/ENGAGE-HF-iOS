//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct MedicationRecommendationSymbol: View {
    let type: MedicationRecommendationType
    
    
    var body: some View {
        Image(systemName: type.style.symbol)
            .resizable()
            .frame(width: 35, height: 35)
            .foregroundStyle(type.style.color)
            .accessibilityLabel(
                String(
                    localized: "Medication Label: \(type.localizedDescription)",
                    comment: "Accessibility label for medication recommendation symbol"
                )
            )
            // The label reads as prose and changes with the language, so the tests match on this instead.
            .accessibilityIdentifier("Medication Label: \(type.rawValue)")
    }
}


#Preview {
    MedicationRecommendationSymbol(type: .targetDoseReached)
}
