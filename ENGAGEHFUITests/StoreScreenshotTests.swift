//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import XCTest


@MainActor
final class StoreScreenshotTests: XCTestCase {
    func testScreenshots() async throws {
        let environment = ProcessInfo.processInfo.environment
        try XCTSkipIf(environment["ENGAGEHF_SCREENSHOT_DIRECTORY"] == nil, "Run through the fastlane screenshots lane.")
        let names = Set((environment["ENGAGEHF_SCREENSHOT_NAMES"] ?? "").components(separatedBy: ","))
        continueAfterFailure = false
        addNotificatinosUIInterruptionMonitor()

        let app = XCUIApplication()
        app.launchArguments = [
            "--skipOnboarding", "--setupTestEnvironment", "--useFirebaseEmulator",
            "--skipRemoteNotificationRegistration"
        ]
        if names == ["06-Bluetooth"] {
            app.launchArguments.append("--testMockDevices")
        }
        app.launch()

        let survey = app.otherElements["Message Card - Symptom Questionnaire"]
        XCTAssertTrue(survey.waitForExistence(timeout: 45), "Start the seeded local Firebase emulators before capturing screenshots.")
        if names.contains("01-Home") {
            try await capture("01-Home", showing: survey)
        }
        if names.contains("02-Heart-Health") {
            try openTab("Heart Health", in: app)
            if !app.buttons["View weight history"].exists {
                let weight = app.buttons["Weight"].firstMatch
                XCTAssertTrue(weight.waitForExistence(timeout: 5))
                weight.tap()
            }
            try await capture("02-Heart-Health", showing: app.staticTexts["Body Weight"].firstMatch)
        }
        if names.contains("03-Medications") {
            try await captureMedication(in: app)
        }
        if names.contains("04-Education") {
            try await captureEducation(in: app)
        }
        if names.contains("05-Symptom-Survey") {
            try openTab("Home", in: app)
            survey.tap()
            let start = app.buttons["Continue"].firstMatch
            XCTAssertTrue(start.waitForExistence(timeout: 10))
            start.tap()
            try await capture("05-Symptom-Survey", showing: app.staticTexts["Showering/bathing"].firstMatch)
        }
        if names.contains("06-Bluetooth") {
            try await captureMeasurement(in: app, survey: survey)
        }
    }

    private func captureMeasurement(in app: XCUIApplication, survey: XCUIElement) async throws {
        if !app.launchArguments.contains("--testMockDevices") {
            app.terminate()
            app.launchArguments.append("--testMockDevices")
            app.launch()
            XCTAssertTrue(survey.waitForExistence(timeout: 45))
        }
        let menu = app.buttons["More"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        app.buttons["Trigger Blood Pressure Measurement"].tap()
        try await capture("06-Bluetooth", showing: app.staticTexts["103/64 mmHg"])
    }

    private func openTab(_ title: String, in app: XCUIApplication) throws {
        let tabs = app.buttons.matching(NSPredicate(format: "label == %@", title))
        XCTAssertTrue(tabs.firstMatch.waitForExistence(timeout: 10))
        // iPad's floating tab bar exposes both a cell and its button to XCTest.
        let tab = try XCTUnwrap(tabs.allElementsBoundByIndex.first(where: \.isHittable))
        tab.tap()
    }

    private func captureMedication(in app: XCUIApplication) async throws {
        try openTab("Medications", in: app)
        let title = "Empagliflozin (Jardiance)"
        let text = app.staticTexts[title].firstMatch
        let row = text.exists ? text : app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30))
        row.tap()
        let details = app.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH 'More Information'")).firstMatch
        try await capture("03-Medications", showing: details)
    }

    private func captureEducation(in app: XCUIApplication) async throws {
        try openTab("Education", in: app)
        let video = app.staticTexts["Thumbnail Overlay Title: Welcome Video"].firstMatch
        XCTAssertTrue(video.waitForExistence(timeout: 30))
        // Wide layouts show the first video beside the library; wait until its player has loaded.
        if app.staticTexts["Video Pane Title"].firstMatch.waitForExistence(timeout: 5) {
            let play = app.buttons["Play video"].firstMatch
            XCTAssertTrue(play.waitForExistence(timeout: 30))
            try await capture("04-Education", showing: play)
        } else {
            try await capture("04-Education", showing: video)
        }
    }

    private func capture(_ name: String, showing element: XCUIElement) async throws {
        let environment = ProcessInfo.processInfo.environment
        let directory = try XCTUnwrap(environment["ENGAGEHF_SCREENSHOT_DIRECTORY"])
        XCTAssertTrue(element.waitForExistence(timeout: 30), "Missing content for \(name)")
        let base = URL(fileURLWithPath: directory, isDirectory: true).appendingPathComponent(name)
        if environment["ENGAGEHF_SCREENSHOT_DISPLAY"] == nil {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: base.appendingPathExtension("png"), options: .atomic)
            return
        }
        try Data().write(to: base.appendingPathExtension("ready"), options: .atomic)
        let captured = base.appendingPathExtension("png").path
        let deadline = ContinuousClock.now + .seconds(30)
        while !FileManager.default.fileExists(atPath: captured), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: captured), "Waiting for the native display capture of \(name)")
    }
}
