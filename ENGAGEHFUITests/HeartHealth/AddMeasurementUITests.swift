//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2024 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest


@MainActor
final class AddMeasurementUITests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()

        continueAfterFailure = false

        let app = XCUIApplication()
        app.launchArguments = [
            "--assumeOnboardingComplete",
            "--setupTestEnvironment",
            "--useFirebaseEmulator",
            "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        
        try await Task.sleep(for: .seconds(2))
        addNotificatinosUIInterruptionMonitor()
        try await Task.sleep(for: .seconds(0.5))
    }

    func testAddingBodyWeight() throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Heart Health")
        
        let expectedUnit = Locale.current.measurementSystem == .us ? "lb" : "kg"
        let inputs = [(expectedUnit, "100")]
        let expectedQuantity = "100.0"
        
        try app.testAddMeasurement(
            id: ("Weight", "Body Weight"),
            inputs: inputs,
            expectedQuantity: (expectedQuantity, expectedUnit)
        )
    }
    
    func testAddingHeartRate() throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.goTo(tab: "Heart Health")
        
        let expectedUnit = "BPM"
        let inputs = [(expectedUnit, "60")]
        let expectedQuantity = ("60", expectedUnit)
        
        try app.testAddMeasurement(
            id: ("HR", "Heart Rate"),
            inputs: inputs,
            expectedQuantity: expectedQuantity
        )
    }
    
    func testAddingBloodPressure() throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        let inputs = [("Systolic", "120"), ("Diastolic", "60")]
        let expectedQuantity = ("120/60", "mmHg")
        
        try app.testAddMeasurement(
            id: ("BP", "Blood Pressure"),
            inputs: inputs,
            expectedQuantity: expectedQuantity
        )
    }
    
    func testSymptomsOffersVitalMeasurements() throws {
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        app.buttons["Heart Health"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Symptoms"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Symptoms"].isSelected)

        let add = app.buttons["Add Measurement"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        for type in ["Body Weight", "Heart Rate", "Blood Pressure", "Symptom Survey"] {
            XCTAssertTrue(app.buttons[type].exists)
        }
        XCTAssertFalse(app.buttons["Symptom Score"].exists)
        app.buttons["Body Weight"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Add Measurement: Body Weight"].waitForExistence(timeout: 5))
    }
}


extension XCUIApplication {
    fileprivate func testAddMeasurement(
        id: (short: String, full: String),
        inputs: [(label: String, value: String)],
        expectedQuantity: (value: String, unit: String)
    ) throws {
        goToHeartHealth(segment: id.short, header: id.full)
        
        let addMeasurement = buttons["Add Measurement: \(id.full)"]
        XCTAssertTrue(addMeasurement.waitForExistence(timeout: 5))
        addMeasurement.tap()

        staticTexts[id.full].assertExists()
        buttons["Cancel"].assertExists()
        
        let addButton = buttons["Add"]
        XCTAssert(addButton.exists && !addButton.isEnabled)
        
        for (count, input) in inputs.enumerated() {
            XCTAssert(staticTexts[input.label].exists)
            
            let inputField = textFields["Input: \(input.label)"]
            XCTAssert(inputField.exists)
            inputField.tap()
            inputField.typeText(input.value)
            
            // Add button shouldn't be enabled until all fields are full
            if count < inputs.count - 1 {
                XCTAssertFalse(addButton.isEnabled)
            }
        }
        
        XCTAssert(addButton.isEnabled)
        addButton.tap()
        
        let currentDate = Date().formatted(date: .abbreviated, time: .omitted)
        scrollToElement(staticTexts["\(id.short) Date: \(currentDate)"].firstMatch)
        staticTexts["\(id.short) Unit: \(expectedQuantity.unit)"].firstMatch.assertExists()
        staticTexts["\(id.short) Quantity: \(expectedQuantity.value)"].firstMatch.assertExists()
    }
}
