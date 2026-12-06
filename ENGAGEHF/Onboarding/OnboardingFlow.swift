//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
@_spi(TestingSupport) import GroveAccount
import GroveFirebaseAccount
import GroveViews
import SwiftUI

/// Displays an multi-step onboarding flow for the ENGAGEHF.
struct OnboardingFlow: View {
    @AppStorage(StorageKeys.onboardingFlowComplete) private var completedOnboardingFlow = false
    
    
    var body: some View {
        ManagedNavigationStack(didComplete: $completedOnboardingFlow) {
            Welcome()
            InterestingModules()
            if !FeatureFlags.disableFirebase {
                AccountOnboarding()
            }
            NotificationPermissions()
        }
    }
}


#if DEBUG
#Preview {
    OnboardingFlow()
        .previewWith(standard: ENGAGEHFStandard()) {
            InvitationCodeModule()
            AccountConfiguration(service: InMemoryAccountService())
        }
}
#endif
