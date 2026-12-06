// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//
// Based on the Stanford Pediatric Apple Watch Study
//

import XCTest


@MainActor
final class OnboardingUITests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        
        continueAfterFailure = false
        
        addUIInterruptionMonitor(withDescription: "Notification permission requests.") { element -> Bool in
            let allowButton = element.buttons["Allow"].firstMatch
            if element.elementType == .alert && allowButton.exists {
                allowButton.tap()
                return true
            } else {
                return false
            }
        }
        
        let app = XCUIApplication()
        app.launchArguments = [
            "--showOnboarding",
            "--useFirebaseEmulator",
            "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        
        try await Task.sleep(for: .seconds(2))
        addNotificatinosUIInterruptionMonitor()
        try await Task.sleep(for: .seconds(0.5))
    }
    
    func testOnboardingFlow() throws {
        let app = XCUIApplication()
        
        let email = "onboarding-\(UUID().uuidString.prefix(8).lowercased())@example.org"
        let password = "12345678"
        
        try app.navigateOnboardingFlow(email: email, password: password)
        app.assertOnboardingComplete()
        
        try app.assertAccountInformation(email: email)
    }
}


extension XCUIApplication {
    fileprivate func navigateOnboardingFlow(
        email: String,
        password: String,
        repeated skipOnRepeat: Bool = false
    ) throws {
        // Welcome
        try navigateWelcome()
        
        // Interesting Modules
        try navigateInterestingModules()
        
        // Account
        try navigateAccount(email: email, password: password)
        
        // Invitation Code
        let invitationCode = ProcessInfo.processInfo.environment["ENGAGEHF_TEST_INVITATION_CODE"] ?? "PATIENT1"
        try navigateInvitationCode(code: invitationCode)
        
        if !skipOnRepeat {
            // Notifications
            try navigateNotifications()
        }
    }
    
    private func navigateWelcome() throws {
        XCTAssert(staticTexts["Welcome to ENGAGE-HF"].waitForExistence(timeout: 5))
        
        XCTAssert(buttons["Learn More"].waitForExistence(timeout: 2))
        buttons["Learn More"].tap()
    }
    
    private func navigateInterestingModules() throws {
        XCTAssert(staticTexts["Key Features"].waitForExistence(timeout: 5))
        
        for _ in 0..<5 {
            XCTAssert(buttons["Next"].waitForExistence(timeout: 2) && buttons["Next"].isHittable)
            buttons["Next"].tap()
        }
    }
    
    private func navigateAccount(email: String, password: String) throws {
        XCTAssert(staticTexts["Your Account"].waitForExistence(timeout: 5))
        
        if buttons["Logout"].waitForExistence(timeout: 2.0) {
            buttons["Logout"].tap()
        }
        
        XCTAssert(buttons["Create Account"].waitForExistence(timeout: 2) && buttons["Create Account"].isHittable)
        buttons["Create Account"].tap()
        
        try createAccount(email: email, password: password)
    }
    
    private func createAccount(email: String, password: String) throws {
        XCTAssert(staticTexts["Create a New Account"].waitForExistence(timeout: 5))
        
        let form = otherElements["Sign-Up Form"]
        let emailField = form.textFields["E-Mail Address"]
        emailField.tap()
        emailField.typeText(email)

        let passwordField = form.secureTextFields["Password"]
        passwordField.tap()
        passwordField.typeText(password)

        // Sign up
        XCTAssert(buttons["Sign Up"].waitForExistence(timeout: 2)
                  && buttons["Sign Up"].isEnabled)
        buttons["Sign Up"].tap()
    }

    private func navigateInvitationCode(code: String) throws {
        let field = textFields["Invitation Code"]
        field.assertExists()
        let savePassword = sheets["Save Password?"].buttons["Not Now"]
        let deadline = ContinuousClock.now + .seconds(15)
        repeat {
            if savePassword.exists, savePassword.isHittable {
                savePassword.tap()
            } else if field.isHittable {
                field.tap()
                if keyboards.firstMatch.waitForExistence(timeout: 1), !savePassword.exists || !savePassword.isHittable {
                    break
                }
            } else {
                _ = savePassword.waitForExistence(timeout: 0.5)
            }
        } while ContinuousClock.now < deadline
        XCTAssertTrue(keyboards.firstMatch.exists && field.isHittable, "The invitation field should accept keyboard input.")
        field.typeText(code)

        XCTAssert(buttons["Redeem Invitation Code"].waitForExistence(timeout: 2)
                  && buttons["Redeem Invitation Code"].isEnabled)
        buttons["Redeem Invitation Code"].tap()
    }
    
    private func navigateNotifications() throws {
        XCTAssert(staticTexts["Notifications"].waitForExistence(timeout: 5))
        
        XCTAssert(buttons["Allow Notifications"].waitForExistence(timeout: 2))
        buttons["Allow Notifications"].tap()
        
        if !staticTexts["Home"].waitForExistence(timeout: 10) {
            XCTAssert(buttons["Skip"].waitForExistence(timeout: 0.5), "No skip notifications button.")
            buttons["Skip"].tap()
        }
    }
    
    fileprivate func assertOnboardingComplete() {
        let tabBar = tabBars["Tab Bar"]
                
        // Regression test: make sure the videos appeared correctly
        XCTAssert(tabBar.buttons["Education"].waitForExistence(timeout: 2))
        tabBar.buttons["Education"].tap()
        XCTAssertFalse(staticTexts["No Educational Videos"].exists)
        
        // Navigate back to home page
        XCTAssert(tabBar.buttons["Home"].waitForExistence(timeout: 0.5))
        tabBar.buttons["Home"].tap()
        
        XCTAssert(staticTexts["Home"].waitForExistence(timeout: 4))
    }
    
    fileprivate func assertAccountInformation(email: String) throws {
        XCTAssertTrue(navigationBars.buttons["Your Account"].waitForExistence(timeout: 2))
        navigationBars.buttons["Your Account"].tap()
        
        XCTAssert(staticTexts["Account Overview"].waitForExistence(timeout: 5))
        XCTAssert(staticTexts[email].waitForExistence(timeout: 5))
        
        XCTAssertTrue(navigationBars.buttons["Close"].waitForExistence(timeout: 0.5))
        navigationBars.buttons["Close"].tap()

        XCTAssertTrue(navigationBars.buttons["Your Account"].waitForExistence(timeout: 2))
        navigationBars.buttons["Your Account"].tap()
        
        XCTAssertTrue(navigationBars.buttons["Edit"].waitForExistence(timeout: 2))
        let logout = buttons["Logout"]
        for _ in 0..<4 {
            if logout.exists, logout.isHittable {
                break
            }
            swipeUp()
        }
        XCTAssertTrue(logout.exists && logout.isHittable)
        navigationBars.buttons["Edit"].tap()

        XCTAssertTrue(navigationBars.buttons["Cancel"].waitForExistence(timeout: 2.0))

        XCTAssertFalse(buttons["Delete Account"].exists)
    }
}
