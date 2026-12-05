//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct MedicationRowContent: View {
    let medication: MedicationDetails
    
    
    var body: some View {
        VStack(alignment: .leading) {
            MedicationDescription(
                title: medication.title,
                description: medication.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? medication.type.localizedDescription
                    : medication.description,
                videoPath: medication.videoPath
            )
                .padding(.vertical, 2)
            
            Divider()
            DosageSummary(dosageInformation: medication.dosageInformation, accessibilityTag: medication.title)
        }
    }
}


#Preview {
    MedicationRowContent(
        medication: MedicationDetails(
            id: "test1",
            title: "Lisinopril",
            subtitle: "Beta Blockers",
            description: "Description of the recommendation",
            videoPath: "videoSections/1/videos/2",
            type: .targetDoseReached,
            dosageInformation: DosageInformation(
                currentSchedule: [
                    DoseSchedule(frequency: 2, quantity: [25]),
                    DoseSchedule(frequency: 1, quantity: [15])
                ],
                targetSchedule: [
                    DoseSchedule(frequency: 2, quantity: [50]),
                    DoseSchedule(frequency: 1, quantity: [25])
                ],
                unit: "mg"
            )
        )
    )
    .previewWith(standard: ENGAGEHFStandard()) {
        NavigationManager()
    }
}
