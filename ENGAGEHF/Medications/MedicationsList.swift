//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct MedicationsList: View {
    @Binding private var expandedIDs: [String]
    let containsRecommendations: Bool
    let currentlyTakenMedications: [MedicationDetails]
    let notCurrentlyTakenMedications: [MedicationDetails]
    
    
    var body: some View {
        if containsRecommendations {
            List {
                if !currentlyTakenMedications.isEmpty {
                    MedicationSection(
                        header: String(localized: "Current Medications", comment: "Medication section header"),
                        medications: currentlyTakenMedications,
                        expandedIDs: $expandedIDs
                    )
                }
                if !notCurrentlyTakenMedications.isEmpty {
                    MedicationSection(
                        header: String(localized: "Medications That May Help", comment: "Medication section header"),
                        medications: notCurrentlyTakenMedications,
                        expandedIDs: $expandedIDs
                    )
                }
                ColorLegend()
            }
                .expandableCardListStyle()
                .headerProminence(.increased)
                .systemTrailingMarginBesideRail()
        } else {
            ContentUnavailableView("No medication recommendations", systemImage: "pill.fill")
                .background(Color(.systemGroupedBackground))
        }
    }
    
    
    init(medications: [MedicationDetails], expandedIDs: Binding<[String]>) {
        self._expandedIDs = expandedIDs
        self.currentlyTakenMedications = medications.currentlyTaken
        self.notCurrentlyTakenMedications = medications.notCurrentlyTaken
        
        // Flag for easily determining whether the ViewModel is empty or not.
        self.containsRecommendations = !self.currentlyTakenMedications.isEmpty || !self.notCurrentlyTakenMedications.isEmpty
    }
}


extension [MedicationDetails] {
    /// A medication is currently taken if its dosage schedule has a non-zero daily intake.
    var currentlyTaken: [MedicationDetails] {
        filter { !$0.dosageInformation.currentDailyIntake.isZero }
    }

    var notCurrentlyTaken: [MedicationDetails] {
        filter { $0.dosageInformation.currentDailyIntake.isZero }
    }
}


#Preview {
    @Previewable @State var expandedIDs: [String] = []
    MedicationsList(
        medications: [
            MedicationDetails(
                id: "test2",
                title: "Lozinopril",
                subtitle: "Beta Blocker",
                description: "Long description goes here",
                videoPath: "videoSections/1/videos/2",
                type: .improvementAvailable,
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
        ],
        expandedIDs: $expandedIDs
    )
        .previewWith(standard: ENGAGEHFStandard()) {
            MedicationsManager()
            NavigationManager()
        }
}
