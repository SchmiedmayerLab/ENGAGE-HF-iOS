//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// The medication list beside the detail on wide screens, in the card style of the Education library.
struct MedicationSidebar: View {
    let medications: [MedicationDetails]
    @Binding var selection: String?
    /// Called when the participant chooses a medication, also when it is already selected.
    var onSelect: (String) -> Void = { _ in }


    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                section(String(localized: "Current Medications", comment: "Medication section header"), medications.currentlyTaken)
                section(String(localized: "Medications That May Help", comment: "Medication section header"), medications.notCurrentlyTaken)
                StudyApplicationListCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Legend")
                            .font(.headline.bold())
                            .accessibilityAddTraits(.isHeader)
                        LegendEntries()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
                }
            }
            .systemHorizontalMargins()
            .padding(.vertical)
        }
        .background(Color(.systemGroupedBackground))
    }


    @ViewBuilder
    private func section(_ header: String, _ medications: [MedicationDetails]) -> some View {
        if !medications.isEmpty {
            StudyApplicationListCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text(header)
                        .font(.headline.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, 12)
                        .padding(.bottom, 4)
                    ForEach(medications.sorted(by: { $0.type > $1.type })) { medication in
                        row(for: medication)
                            // The highlight reaches toward the card edge while the text stays aligned with the header.
                            .padding(.horizontal, -12)
                    }
                }
                .padding(.bottom, 12)
            }
        }
    }

    private func row(for medication: MedicationDetails) -> some View {
        let isSelected = selection == medication.id
        return Button {
            selection = medication.id
            onSelect(medication.id)
        } label: {
            RecommendationSummary(medication: medication)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                // Selection follows the sidebar convention: a tinted rounded fill behind the row, without an outline.
                .background(isSelected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
                .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
