//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import GroveViews
import OSLog
import SwiftUI


@main
struct ENGAGEHF: App {
    static var appName: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: kCFBundleNameKey as String) as? String
    }


    @UIApplicationDelegateAdaptor(ENGAGEHFDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .testingSetup()
                .grove(appDelegate)
        }
    }
}
