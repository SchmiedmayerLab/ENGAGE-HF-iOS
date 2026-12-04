//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct MedicationDetail: View {
    let medication: MedicationDetails
    @Environment(NavigationManager.self) private var navigationManager


    var body: some View {
        // Built like the video pane: the title, subtitle and card share one content edge.
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(medication.title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(medication.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                card
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .systemHorizontalMargins()
            .padding(.top)
        }
        .background(Color(.systemGroupedBackground))
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    Text(medication.type.localizedDescription)
                } icon: {
                    Image(systemName: medication.type.style.symbol)
                        .foregroundStyle(medication.type.style.color)
                }
                .font(.headline)
                if !medication.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(medication.description)
                }
            }
            Divider()
            DosageSummary(dosageInformation: medication.dosageInformation, accessibilityTag: medication.title)
            let action = MessageAction(from: medication.videoPath)
            if action != .unknown {
                Divider()
                Button {
                    Task { await navigationManager.execute(action) }
                } label: {
                    Label("More Information", systemImage: "info.circle")
                }
                .accessibilityLabel("\(medication.title) More Information")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    }
}
