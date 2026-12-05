//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2024 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest


@MainActor
final class MessagesUITests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()

        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments = [
            "--assumeOnboardingComplete",
            "--useFirebaseEmulator",
            "--setupTestEnvironment",
            "--setupTestMessages",
            "--setupTestVideos",
            "--testMockDevices",
            "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        
        try await Task.sleep(for: .seconds(2))
        addNotificatinosUIInterruptionMonitor()
        try await Task.sleep(for: .seconds(0.5))
    }
    
    func testProcessingState() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        let moreButton = app.buttons["More"]
        XCTAssert(moreButton.waitForExistence(timeout: 0.5), "More button not found")
        moreButton.tap()
        
        XCTAssert(app.buttons["Trigger Blood Pressure Measurement"].waitForExistence(timeout: 0.5))
        app.buttons["Trigger Blood Pressure Measurement"].tap()
        
        // Verify measurements appear and save them
        XCTAssert(app.staticTexts["Measurement Recorded"].waitForExistence(timeout: 2.0))
        XCTAssert(app.staticTexts["103/64 mmHg"].exists)
        XCTAssert(app.staticTexts["62 BPM"].exists)
        
        app.buttons["Save"].tap()
        try? await Task.sleep(for: .seconds(1))
        
        // Verify processing state appears on related message
        let vitalsMessage = app.otherElements["Message Card - Vitals"]
        // The processing states appear once the app starts saving the data, which can take seconds on a busy emulator.
        XCTAssert(vitalsMessage.waitForExistence(timeout: .uiTestTimeout))
        XCTAssert(vitalsMessage.staticTexts["Processing 2 measurements..."].waitForExistence(timeout: .uiTestTimeout))
        
        // Start questionnaire
        let questionnaireMessage = app.otherElements["Message Card - Symptom Questionnaire"]
        XCTAssert(questionnaireMessage.exists)
        XCTAssert(questionnaireMessage.isHittable)
        
        questionnaireMessage.tap()
        let next = app.buttons["PrimaryAction"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()

        app.buttons["Choice:true"].tap()
        let vanilla = app.buttons["Choice:urn:uuid:108f3ec2-1c17-4c1e-8ab6-34f049eb7aa9|vanilla"]
        if !vanilla.isHittable {
            app.swipeUp()
        }
        vanilla.tap()
        let sprinkles = app.buttons["Choice:urn:uuid:07823547-9166-4913-96e3-b9115faee5e2|sprinkles"]
        if !sprinkles.isHittable {
            app.swipeUp()
        }
        sprinkles.tap()
        XCTAssertTrue(next.isEnabled)
        next.tap()

        // Verify the processing states are still shown
        XCTAssert(vitalsMessage.staticTexts["Processing 2 measurements..."].waitForExistence(timeout: .uiTestTimeout))
        XCTAssert(questionnaireMessage.staticTexts["Processing questionnaire..."].waitForExistence(timeout: .uiTestTimeout))
    }
    
    func testDismissMessages() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        // Directly dismiss by tapping dismiss button
        let medicationChangeMessage = app.otherElements["Message Card - Medication Change"]
        medicationChangeMessage.assertExists()

        medicationChangeMessage.buttons["Dismiss Button"].tap()
        medicationChangeMessage.assertDisappears("Tapped dismiss but message is still present.")
        
        
        // Indirectly dismiss by completing action
        let uptitrationMessage = app.otherElements["Message Card - Medication Uptitration"]
        uptitrationMessage.assertExists()
        XCTAssert(uptitrationMessage.isHittable)

        uptitrationMessage.tap()
        app.staticTexts["Medications"].assertExists()
        app.goTo(tab: "Home")
        uptitrationMessage.assertDisappears()
        
        
        // Make sure the non-dismissible message is not dismissed on tap
        let vitalsMessage = app.otherElements["Message Card - Vitals"]
        vitalsMessage.assertExists()
        XCTAssert(vitalsMessage.isHittable)

        vitalsMessage.tap()
        app.staticTexts["Heart Health"].assertExists()
        app.goTo(tab: "Home")
        vitalsMessage.assertExists()
    }
    
    func testPlayVideoAction() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        let isWide = app.windows.firstMatch.horizontalSizeClass == .regular
        let paneTitle = app.staticTexts.matching(identifier: "Video Pane Title")
        if isWide {
            // Wide layouts preselect the message's video, the first one, so the test first selects another.
            app.goTo(tab: "Education")
            let row = app.staticTexts["Thumbnail Overlay Title: Short Description"].firstMatch
            row.assertExists()
            row.tap()
            paneTitle.matching(NSPredicate(format: "label == %@", "Short Description")).firstMatch.assertExists()
        }
        app.goTo(tab: "Home")
        
        let medicationChangeMessage = app.otherElements["Message Card - Medication Change"]
        XCTAssert(medicationChangeMessage.exists)
        XCTAssert(medicationChangeMessage.isHittable)
        
        medicationChangeMessage.tap()
        try? await Task.sleep(for: .seconds(1))
        
        // Make sure we arrive at the video player view
        XCTAssert(app.staticTexts["No Description"].exists)
        
        // Wide layouts show the video beside the library, so there is no navigation back to it.
        if isWide {
            paneTitle.matching(NSPredicate(format: "label == %@", "No Description")).firstMatch.assertExists()
            XCTAssert(app.staticTexts["Education"].exists)
            return
        }
        // Make sure we navigate back to education tab from video player view
        XCTAssert(app.buttons["Education"].exists)
        app.navigationBars.buttons["Education"].tap()
        XCTAssert(app.staticTexts["Education"].waitForExistence(timeout: 1))
    }
    
    func testCompleteQuestionnaireAction() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        let questionnaireMessage = app.otherElements["Message Card - Symptom Questionnaire"]
        XCTAssert(questionnaireMessage.exists)
        XCTAssert(questionnaireMessage.isHittable)
        
        questionnaireMessage.tap()
        try? await Task.sleep(for: .seconds(1))
        
        XCTAssert(app.buttons["Close"].waitForExistence(timeout: 1))
        XCTAssert(app.staticTexts["Form Example"].waitForExistence(timeout: 1))
    }
    
    func testSeeMedicationsAction() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        let medicationUptitrationMessage = app.otherElements["Message Card - Medication Uptitration"]
        XCTAssert(medicationUptitrationMessage.exists)
        XCTAssert(medicationUptitrationMessage.isHittable)
        
        medicationUptitrationMessage.tap()
        try? await Task.sleep(for: .seconds(1))
        
        XCTAssert(app.staticTexts["Medications"].waitForExistence(timeout: 1))
    }
    
    func testSeeHeartHealthAction() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        let vitalsMessage = app.otherElements["Message Card - Vitals"]
        XCTAssert(vitalsMessage.exists)
        XCTAssert(vitalsMessage.isHittable)
        
        vitalsMessage.tap()
        try? await Task.sleep(for: .seconds(1))
        
        XCTAssert(app.staticTexts["Heart Health"].waitForExistence(timeout: 1))
    }
    
    func testUnsupportedAction() async throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        let unknownActionMessage = app.otherElements["Message Card - Unknown"]
        XCTAssert(unknownActionMessage.exists)
        
        unknownActionMessage.tap()
        try? await Task.sleep(for: .seconds(1))
        
        XCTAssert(app.otherElements["Message Card - Unknown"].waitForExistence(timeout: 1))
    }
    
    func testMessagesAppear() throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Home")
        
        let medicationChangeMessage = app.otherElements["Message Card - Medication Change"]
        XCTAssert(medicationChangeMessage.exists)
        
        try validateMessageCard(
            card: medicationChangeMessage,
            expectedTitle: "Medication Change",
            expectedDescription: "Your medication has been changed. Watch the video for more information.",
            expectedAction: "Play Video",
            isDismissible: true
        )
        
        let uptitrationMessage = app.otherElements["Message Card - Medication Uptitration"]
        XCTAssert(uptitrationMessage.exists)
        
        try validateMessageCard(
            card: uptitrationMessage,
            expectedTitle: "Medication Uptitration",
            expectedDescription: nil,
            expectedAction: "See Medications",
            isDismissible: true
        )
        
        let vitalsMessage = app.otherElements["Message Card - Vitals"]
        XCTAssert(vitalsMessage.exists)
        
        try validateMessageCard(
            card: vitalsMessage,
            expectedTitle: "Vitals",
            expectedDescription: "Please take blood pressure and weight measurements.",
            expectedAction: "See Heart Health",
            isDismissible: false
        )
        
        let unknownMessage = app.otherElements["Message Card - Unknown"]
        XCTAssert(unknownMessage.exists)
        
        try validateMessageCard(
            card: unknownMessage,
            expectedTitle: "Unknown",
            expectedDescription: nil,
            expectedAction: "",
            isDismissible: false
        )
    }
    
    
    private func validateMessageCard(
        card: XCUIElement,
        expectedTitle: String,
        expectedDescription: String?,
        expectedAction: String,
        isDismissible: Bool
    ) throws {
        let expectedCardLabel = """
        Message: \(expectedTitle), \
        description: \(expectedDescription ?? "No description"), \
        action: \(expectedAction).
        """
        XCTAssertEqual(expectedCardLabel, card.label)
        
        XCTAssert(card.images[expectedAction + " Symbol"].exists)
        XCTAssert(card.staticTexts[expectedTitle].exists)
        
        if !expectedAction.isEmpty {
            XCTAssert(card.staticTexts[expectedAction].exists)
        } else {
            XCTAssertFalse(card.staticTexts["Message Action"].exists)
        }
        
        if let expectedDescription {
            XCTAssert(card.staticTexts[expectedDescription].exists)
        } else {
            XCTAssertFalse(card.staticTexts["Message Description"].exists)
        }
        
        XCTAssertEqual(card.buttons["Dismiss Button"].exists, isDismissible)
    }
}
