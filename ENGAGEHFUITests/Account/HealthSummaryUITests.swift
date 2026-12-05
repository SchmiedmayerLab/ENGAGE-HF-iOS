//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2024 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest


@MainActor
final class HealthSummaryUITests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments = [
            "--assumeOnboardingComplete",
            "--setupTestEnvironment",
            "--setupTestMessages",
            "--setupTestUserMetaData",
            "--useFirebaseEmulator",
            "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        
        try await Task.sleep(for: .seconds(2))
        addNotificatinosUIInterruptionMonitor()
        try await Task.sleep(for: .seconds(0.5))
    }

    
    func testHealthSummaryView() throws {
        let app = XCUIApplication()
        
        app.goTo(tab: "Home")
        
        app.buttons["Your Account"].assertExists()
        app.buttons["Your Account"].tap()

        app.buttons["Health Summary"].assertExists()
        app.buttons["Health Summary"].tap()

        app.staticTexts["Health Summary"].assertExists()
        app.segmentedControls.buttons["PDF"].assertExists()
        app.segmentedControls.buttons["QR Code"].assertExists()

        // The share link only appears once the summary has been exported, which is a round trip rather
        // than a render.
        app.buttons["Share Link"].assertExists()

        app.segmentedControls.buttons["QR Code"].tap()

        app.buttons["Share Link"].assertExists()
        app.staticTexts["Health Summary QR Code"].assertExists()
        app.staticTexts["One-time Code"].assertExists()

        app.buttons["BackButton"].tap()
        app.segmentedControls.buttons["QR Code"].assertDisappears()
        app.staticTexts["Account Overview"].assertExists()
        app.buttons["Health Summary"].assertExists()
    }

    func testClosingDashboardHealthSummary() {
        let app = XCUIApplication()
        let appointment = app.otherElements["Message Card - Appointment Reminder"]
        app.scrollToElement(appointment)
        appointment.tap()

        app.staticTexts["Health Summary"].assertExists()
        let close = app.buttons["Close"]
        close.assertExists()
        close.tap()
        app.segmentedControls.buttons["PDF"].assertDisappears()
        appointment.assertExists()
    }
}
