//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
@_spi(TestingSupport) import GroveAccount
import GroveBluetooth
import GroveBluetoothServices
import GroveDevices
import GroveDevicesUI
import GroveViews
import SwiftUI


struct HomeView: View {
    enum Tabs: String, CaseIterable, Hashable {
        case home
        case heart
        case medications
        case education
    }

    
    @Environment(HealthMeasurements.self) private var measurements
    @Environment(ENGAGEHFStandard.self) private var standard
    @Environment(NavigationManager.self) private var navigationManager
    @Environment(NotificationManager.self) private var notificationManager
    @Environment(Account.self) private var account: Account?
    @Environment(PairedDevices.self) private var pairedDevices

    // periphery:ignore - Periphery 3.8 does not count uses through the binding.
    @State private var presentingAccount = false
    

    var body: some View {
        @Bindable var measurements = measurements
        @Bindable var navigationManager = navigationManager
        @Bindable var notificationManager = notificationManager

        Group {
            if account?.details?.disabled ?? false {
                StudyConcluded(presentingAccount: $presentingAccount)
            } else {
                TabView(selection: $navigationManager.selectedTab) {
                    Tab("Home", systemImage: "house", value: Tabs.home) {
                        Dashboard(presentingAccount: $presentingAccount)
                    }
                    Tab("Heart Health", systemImage: "heart", value: Tabs.heart) {
                        HeartHealth(presentingAccount: $presentingAccount)
                    }
                    Tab("Medications", systemImage: "pill.fill", value: Tabs.medications) {
                        Medications(presentingAccount: $presentingAccount)
                    }
                    Tab("Education", systemImage: "brain", value: Tabs.education) {
                        Education(presentingAccount: $presentingAccount)
                    }
                }
            }
        }
            .sheet(isPresented: $navigationManager.showHealthSummary) {
                NavigationStack {
                    HealthSummaryView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                DismissButton()
                            }
                        }
                }
            }
            .sheet(item: $navigationManager.questionnaireId) { questionnaireId in
                QuestionnaireSheetView(questionnaireId: questionnaireId)
            }
            .sheet(isPresented: $presentingAccount) {
                AccountSheet()
            }
            .sheet(isPresented: $measurements.shouldPresentMeasurements) {
                MeasurementsRecordedSheet { samples in
                    try await standard.addMeasurement(samples: samples)
                }
            }
            .viewStateAlert(state: $notificationManager.state)
            .onAppear {
                if #available(iOS 18, *) {
                    if pairedDevices.needsAccessorySetupKitMigration {
                        pairedDevices.showAccessoryMigration()
                    }
                }
            }
    }
}


#if DEBUG
#Preview("Home") {
    HomeView()
        .previewWith(standard: ENGAGEHFStandard()) {
            AccountConfiguration(service: InMemoryAccountService())
            HealthMeasurements()
            MessageManager()
            PairedDevices()
            ConfigureTipKit()
            Bluetooth {}
            VitalsManager()
            NavigationManager()
            VideoManager()
            MedicationsManager()
            NotificationManager()
        }
}

#Preview("Home - Disabled") {
    var details = AccountDetails()
    details.userId = "lelandstanford@stanford.edu"
    details.name = PersonNameComponents(givenName: "Leland", familyName: "Stanford")
    details.disabled = true

    return HomeView()
        .previewWith(standard: ENGAGEHFStandard()) {
            AccountConfiguration(service: InMemoryAccountService(), activeDetails: details)
            HealthMeasurements()
            NavigationManager()
            NotificationManager()
        }
}
#endif
