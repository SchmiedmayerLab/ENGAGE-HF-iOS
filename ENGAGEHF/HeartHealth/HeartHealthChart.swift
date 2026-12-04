//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


enum HeartHealthChartSheet: Hashable, Identifiable {
    case history(GraphSelection)
    case explanation(GraphSelection, title: String, text: String)

    var id: Self { self }
}


struct HeartHealthChart<Plot: View, Header: View>: View {
    let selection: GraphSelection
    let quantityName: String
    let explanation: String
    let present: ((HeartHealthChartSheet) -> Void)?
    @ViewBuilder let plot: () -> Plot
    @ViewBuilder let header: () -> Header

    var body: some View {
        if let present {
            VStack(alignment: .leading, spacing: 16) {
                header()
                plot()
                    .environment(\.isHeartHealthOverview, true)
                ExpandableText(text: explanation, lineLimit: 3) {
                    present(.explanation(selection, title: quantityName, text: explanation))
                }
                .font(.subheadline)

                Button {
                    present(.history(selection))
                } label: {
                    Text(selection.historyActionTitle)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .tint(.accentColor)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
        } else {
            Section {
                plot()
            } header: {
                header().padding(.horizontal, -16)
            }
        }
    }
}


extension EnvironmentValues {
    @Entry var isHeartHealthOverview = false
}
