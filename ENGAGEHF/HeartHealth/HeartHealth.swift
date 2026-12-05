//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
@_spi(TestingSupport) import GroveAccount
import GroveViews
import SwiftUI


struct HeartHealth: View {
    @Binding var presentingAccount: Bool
    
    @Environment(NavigationManager.self) private var navigationManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    // periphery:ignore - Periphery 3.8 does not count uses through the binding.
    @State private var addingMeasurement: GraphSelection?
    @State private var chartSheet: HeartHealthChartSheet?
    @State private var symptomsType = SymptomsType.overall
    @State private var resolutions: [GraphSelection: DateGranularity] = [:]

    private var isOverview: Bool {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
    }
    
    
    var body: some View {
        @Bindable var navigationManager = navigationManager
        
        NavigationStack {
            Group {
                if isOverview {
                    overview
                } else {
                    VStack {
                        GraphPicker(selection: $navigationManager.heartHealthVitalSelection)
                            .systemHorizontalMargins()
                        records(for: navigationManager.heartHealthVitalSelection, showsChart: true)
                    }
                }
            }
                .navigationTitle("Heart Health")
                .toolbar {
                    // Both trailing, declared in order, so Account stays outermost as on the other tabs.
                    ToolbarItem(placement: .topBarTrailing) {
                        TriggerNewMeasurementButton(
                            selection: $navigationManager.heartHealthVitalSelection,
                            addingMeasurement: $addingMeasurement,
                            showsMenu: isOverview
                        )
                    }
                    if AccountButton.shouldDisplay {
                        ToolbarItem(placement: .topBarTrailing) {
                            AccountButton(isPresented: $presentingAccount)
                        }
                    }
                }
                .background(Color(.systemGroupedBackground))
        }
        .sheet(item: $addingMeasurement) { measurement in
            AddMeasurementView(for: measurement)
        }
        .sheet(item: $chartSheet) { sheet in
            NavigationStack {
                sheetContent(for: sheet)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { DismissButton() }
                    }
            }
        }
        .onChange(of: navigationManager.requestedVitalHistory, initial: true) { _, request in
            guard let request else {
                return
            }
            if isOverview {
                chartSheet = .history(request)
            }
            navigationManager.requestedVitalHistory = nil
        }
    }

    private var overview: some View {
        ScrollView {
            // Two columns rather than a grid, so that each stays on its side of a fold.
            FoldAwareColumns(spacing: 24) {
                VStack(spacing: 20) {
                    SymptomsGraphSection(symptomsType: $symptomsType, present: present)
                        .onChange(of: symptomsType) { navigationManager.heartHealthVitalSelection = .symptoms }
                    vitalsChart(.heartRate)
                }
            } trailing: {
                VStack(spacing: 20) {
                    vitalsChart(.weight)
                    vitalsChart(.bloodPressure)
                }
            }
            .systemHorizontalMargins()
            .padding(.vertical)
        }
    }

    private func vitalsChart(_ type: VitalsType) -> some View {
        VitalsGraphSection(vitalsType: type, granularity: resolution(for: type.graphType), present: present)
    }

    private func records(for selection: GraphSelection, showsChart: Bool) -> some View {
        VitalsList(
            vitalSelection: selection,
            symptomsType: $symptomsType,
            granularity: resolution(for: selection),
            showsChart: showsChart
        )
    }

    private func present(_ sheet: HeartHealthChartSheet) {
        switch sheet {
        case let .history(selection), let .explanation(selection, _, _):
            navigationManager.heartHealthVitalSelection = selection
        }
        chartSheet = sheet
    }

    @ViewBuilder
    private func sheetContent(for sheet: HeartHealthChartSheet) -> some View {
        switch sheet {
        case .history(let selection):
            records(for: selection, showsChart: false)
                .navigationTitle(selection.fullName)
        case let .explanation(_, title, text):
            ScrollView {
                Text(text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .navigationTitle("About \(title)")
            .presentationDetents([.medium, .large])
        }
    }

    private func resolution(for selection: GraphSelection) -> Binding<DateGranularity> {
        Binding {
            resolutions[selection] ?? .daily
        } set: { value in
            resolutions[selection] = value
            navigationManager.heartHealthVitalSelection = selection
        }
    }
}


#Preview {
    HeartHealth(presentingAccount: .constant(false))
        .previewWith(standard: ENGAGEHFStandard()) {
            AccountConfiguration(service: InMemoryAccountService())
            VitalsManager()
            MessageManager()
            NavigationManager()
        }
}
