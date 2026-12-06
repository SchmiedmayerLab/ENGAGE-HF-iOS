//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct Medications: View {
    @Binding var presentingAccount: Bool
    
    @Environment(MedicationsManager.self) private var medicationsManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var expandedIDs: [String] = []
    @State private var selectedID: String?
    /// The medication the app selected for the wide layout; it is not carried into the compact list.
    @State private var automaticSelection: String?

    private var usesColumns: Bool {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        Group {
            if usesColumns && !medicationsManager.medications.isEmpty {
                // One navigation stack with two panes, so the title and Account sit where they do on the other tabs.
                NavigationStack {
                    FoldAwareColumns(spacing: 0, leadingFraction: 0.36) {
                        MedicationSidebar(medications: medicationsManager.medications, selection: $selectedID) { id in
                            automaticSelection = nil
                            expandedIDs = [id]
                        }
                    } trailing: {
                        detail
                    }
                    .navigationTitle("Medications")
                    .toolbar {
                        accountToolbar
#if DEBUG
                        testMedicationsToolbar
#endif
                    }
                    .background(Color(.systemGroupedBackground))
                }
                .onAppear {
                    if let expanded = expandedIDs.last {
                        selectedID = expanded
                    } else {
                        preselectFirstMedication()
                    }
                }
            } else {
                compactList
            }
        }
        .onChange(of: medicationsManager.medications.map(\.id)) { _, ids in
            expandedIDs.removeAll { !ids.contains($0) }
            if let selectedID, !ids.contains(selectedID) {
                self.selectedID = nil
            }
            if usesColumns && selectedID == nil {
                preselectFirstMedication()
            }
        }
    }


    /// The first current medication in list order, or the first one that may help when none is taken.
    private var firstMedicationID: String? {
        let medications = medicationsManager.medications
        let first = medications.currentlyTaken.max { $0.type < $1.type } ?? medications.notCurrentlyTaken.max { $0.type < $1.type }
        return first?.id
    }

    @ViewBuilder private var detail: some View {
        if let id = selectedID,
           let medication = medicationsManager.medications.first(where: { $0.id == id }) {
            MedicationDetail(medication: medication)
                .id(id)
        } else {
            ContentUnavailableView("Select a Medication", systemImage: "pill")
                .background(Color(.systemGroupedBackground))
        }
    }

    @ToolbarContentBuilder private var accountToolbar: some ToolbarContent {
        if AccountButton.shouldDisplay {
            ToolbarItem(placement: .topBarTrailing) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }

    private var compactList: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                MedicationsList(medications: medicationsManager.medications, expandedIDs: $expandedIDs)
                    .navigationTitle("Medications")
                    .toolbar {
                        accountToolbar
#if DEBUG
                        testMedicationsToolbar
#endif
                    }
                    .onAppear {
                        // A selection exists only after the wide layout, so the list scrolls to the participant's choice once.
                        if let selectedID, selectedID != automaticSelection {
                            proxy.scrollTo(selectedID, anchor: .top)
                        }
                        selectedID = nil
                        automaticSelection = nil
                    }
            }
        }
    }

#if DEBUG
    @ToolbarContentBuilder private var testMedicationsToolbar: some ToolbarContent {
        if FeatureFlags.setupTestMedications {
            ToolbarItem(placement: .secondaryAction) {
                Button(action: { medicationsManager.injectTestMedications() }) {
                    Label { Text(verbatim: "Add Medications") } icon: { Image(systemName: "heart.text.square") }
                }
            }
        }
    }
#endif

    private func preselectFirstMedication() {
        selectedID = firstMedicationID
        automaticSelection = selectedID
    }
}


#Preview {
    Medications(presentingAccount: .constant(false))
        .previewWith(standard: ENGAGEHFStandard()) {
            MedicationsManager()
        }
}
