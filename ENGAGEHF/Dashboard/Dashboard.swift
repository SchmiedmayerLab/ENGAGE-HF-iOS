//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
@_spi(TestingSupport) import GroveAccount
@_spi(TestingSupport) import GroveDevices
import SwiftUI


struct Dashboard: View {
    @Binding var presentingAccount: Bool

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(MessageManager.self) private var messageManager
    @State private var isFolded = false
    // periphery:ignore - Periphery 3.8 does not count uses through the binding.
    @State private var measurementType = GraphSelection.symptoms
    // periphery:ignore - Periphery 3.8 does not count uses through the binding.
    @State private var addingMeasurement: GraphSelection?

    private var isWide: Bool {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
    }

    @ViewBuilder private var sections: some View {
        if isWide && !messageManager.messages.isEmpty {
            FoldAwareColumns(spacing: 20) {
                messages
            } trailing: {
                vitals
            }
        } else if isWide && isFolded {
            // Without messages, the vitals stay in the leading region instead of spanning the fold.
            FoldAwareColumns(spacing: 20) {
                vitals
            } trailing: {
                Color.clear
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if !messageManager.messages.isEmpty {
                    messages
                }
                vitals
            }
        }
    }

    // Declared in order, so Account stays outermost as on the other tabs.
    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            TriggerNewMeasurementButton(selection: $measurementType, addingMeasurement: $addingMeasurement, showsMenu: true)
        }
        if AccountButton.shouldDisplay {
            ToolbarItem(placement: .topBarTrailing) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }

    private var messages: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            MessagesSection()
        }
    }

    private var vitals: some View {
        VStack(alignment: .leading, spacing: 12) {
            RecentVitalsSection(tileColumns: vitalsColumns)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Square tiles beside the messages, or all three in one row when there are none; the compact stack otherwise.
    private var vitalsColumns: Int? {
        guard isWide else {
            return nil
        }
        return messageManager.messages.isEmpty && !isFolded ? 3 : 2
    }

#if DEBUG
    @Environment(HealthMeasurements.self) private var measurements
#endif

    
    var body: some View {
        NavigationStack {
            ScrollView {
                sections
                    .systemHorizontalMargins()
                    .padding(.vertical)
            }
                .background(Color(.systemGroupedBackground))
                .onGeometryChange(for: Bool.self) { verticalFold(in: $0) != nil } action: { isFolded = $0 }
                .navigationTitle("Home")
                .toolbar { toolbar }
                .sheet(item: $addingMeasurement) { measurement in
                    AddMeasurementView(for: measurement)
                }
#if DEBUG
                .toolbar {
                    mockMeasurementActions
                }
#endif
        }
    }

#if DEBUG
    // Labelled verbatim: these drive the mock devices during development and are never shown to a participant.
    @ToolbarContentBuilder private var mockMeasurementActions: some ToolbarContent {
        if FeatureFlags.testMockDevices {
            ToolbarItemGroup(placement: .secondaryAction) {
                Button(action: { measurements.loadMockWeightMeasurement() }) {
                    Label { Text(verbatim: "Trigger Weight Measurement") } icon: { Image(systemName: "scalemass.fill") }
                }
                Button(action: { measurements.loadMockBloodPressureMeasurement() }) {
                    Label { Text(verbatim: "Trigger Blood Pressure Measurement") } icon: { Image(systemName: "drop.fill") }
                }
                Button(action: { measurements.shouldPresentMeasurements = true }) {
                    Label { Text(verbatim: "Show Measurements") } icon: { Image(systemName: "heart.text.square") }
                }
            }
        }
    }
#endif
}


#if DEBUG
#Preview {
    Dashboard(presentingAccount: .constant(false))
        .previewWith(standard: ENGAGEHFStandard()) {
            AccountConfiguration(service: InMemoryAccountService())
            MessageManager()
            HealthMeasurements(mock: [.weight(.mockWeighSample)])
            VitalsManager()
        }
}
#endif
