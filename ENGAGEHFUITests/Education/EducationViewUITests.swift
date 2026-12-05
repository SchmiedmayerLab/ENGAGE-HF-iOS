//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2024 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest


@MainActor
final class EducationViewUITests: XCTestCase {
    private static let skipVideoTestsOnCI = true
    
    override func setUp() async throws {
        try await super.setUp()
        continueAfterFailure = false
        
        let app = XCUIApplication()
        app.launchArguments = [
            "--assumeOnboardingComplete",
            "--setupTestEnvironment",
            "--useFirebaseEmulator",
            "--setupTestVideos",
            "--skipRemoteNotificationRegistration"
        ]
        app.launch()
        
        try await Task.sleep(for: .seconds(2))
        addNotificatinosUIInterruptionMonitor()
        try await Task.sleep(for: .seconds(0.5))
    }
    
    
    func testSelectedVideoSurvivesRotation() {
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original.isLandscape ? original : .portrait }
        device.orientation = .portrait

        let app = XCUIApplication()
        app.goTo(tab: "Education")
        let window = app.windows.firstMatch
        let portraitSize = window.frame.size
        // Not the first video, which wide layouts select automatically.
        let title = "Short Description"
        // Wide layouts show the video beside the library and name it in the pane; compact layouts push it with a navigation title.
        let paneTitle = app.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label == %@", "Video Pane Title", title)).firstMatch
        let navigationTitle = app.navigationBars[title].firstMatch
        func showsDetail() -> Bool {
            let shown = NSPredicate { _, _ in paneTitle.exists || navigationTitle.exists }
            return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: shown, object: nil)], timeout: 6) == .completed
        }
        let row = app.staticTexts["Thumbnail Overlay Title: \(title)"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(showsDetail())
        let players = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "EducationPlayer-"))
        let player = players.firstMatch
        XCTAssertTrue(player.waitForExistence(timeout: 5))
        let playerID = player.identifier
        device.orientation = .landscapeLeft
        let landscape = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            window.frame.width > window.frame.height
        }, object: window)
        XCTAssertEqual(XCTWaiter.wait(for: [landscape], timeout: 8), .completed)
        XCTAssertTrue(showsDetail())
        XCTAssertTrue(players.matching(identifier: playerID).firstMatch.waitForExistence(timeout: 5))
        device.orientation = .portrait
        let portrait = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            window.frame.size == portraitSize
        }, object: window)
        XCTAssertEqual(XCTWaiter.wait(for: [portrait], timeout: 8), .completed)
        XCTAssertTrue(showsDetail())
        XCTAssertTrue(players.matching(identifier: playerID).firstMatch.waitForExistence(timeout: 5))
        if !paneTitle.exists {
            let back = app.buttons["BackButton"]
            XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 5))
            back.tap()
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            XCTAssertTrue(row.isHittable)
        }
    }

    func testLongDescriptionVideoView() async throws {
        try XCTSkipIf(Self.skipVideoTestsOnCI, "Skipping test due to an issue loading videos from the CI system; should be run locally.")
        
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        app.goTo(tab: "Education")
        
        let thumbnailOverlay = app.staticTexts["Thumbnail Overlay Title: Long Description"]
        XCTAssert(thumbnailOverlay.waitForExistence(timeout: 2))
        
        thumbnailOverlay.tap()
        
        // Validate navigation bar
        XCTAssert(app.buttons["Education"].waitForExistence(timeout: 2))
        
        let expectedNavigationTitle = app.navigationBars["Long Description"]
        XCTAssert(expectedNavigationTitle.waitForExistence(timeout: 2))
        
        // Validate video player
        XCTAssert(app.staticTexts["Installing ENGAGE-HF App and Connecting Omron Devices"].waitForExistence(timeout: 5))
        XCTAssert(app.links["Education For Patients By Dr Zahra Azizi, MD, MSc"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].isHittable)
        
        // Validate video description
        let expectedDescription = """
        Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
        In this video, we’ll walk you through the installation process, from downloading the app to setting \
        it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
        pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
        first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
        Watch now to get the most out of your app and start monitoring your health with ease!
        
        ENGAGE-HF features seemless bluetooth connectivity that allows you to pair your devices and take \
        measurements without ever leaving the app. Simply set your device to pair-mode, and ENGAGE-HF will \
        automatically connect with the device and ask if you would like to pair. Then, whenever you take a \
        measurement, that measurement will automatically show up on the app!
        """
        
        let scrollableText = app.scrollViews["Video Description: Long Description"]
        XCTAssert(scrollableText.exists)
        
        let descriptionText = scrollableText.staticTexts["Scrollable Text"]
        XCTAssert(descriptionText.exists)
        XCTAssertEqual(descriptionText.label, expectedDescription)
    }
    
    
    func testShortDescrtiptionVideoView() async throws {
        try XCTSkipIf(Self.skipVideoTestsOnCI, "Skipping test due to an issue loading videos from the CI system; should be run locally.")
        
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        app.goTo(tab: "Education")
        
        let thumbnailOverlay = app.staticTexts["Thumbnail Overlay Title: Short Description"]
        XCTAssert(thumbnailOverlay.waitForExistence(timeout: 0.5))
        
        thumbnailOverlay.tap()
        
        // Validate navigation bar
        XCTAssert(app.buttons["Education"].waitForExistence(timeout: 2))
        
        let expectedNavigationTitle = app.navigationBars["Short Description"]
        XCTAssert(expectedNavigationTitle.waitForExistence(timeout: 2))
        
        // Validate video player
        XCTAssert(app.staticTexts["Beta Blockers for Heart Failure"].waitForExistence(timeout: 5))
        XCTAssert(app.links["Education For Patients By Dr Zahra Azizi, MD, MSc"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].isHittable)
        
        // Validate video description
        let expectedDescription = """
        Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
        In this video, we’ll walk you through the installation process, from downloading the app to setting \
        it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
        pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
        first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
        Watch now to get the most out of your app and start monitoring your health with ease!
        """
        
        let scrollableText = app.scrollViews["Video Description: Short Description"]
        XCTAssert(scrollableText.exists)
        
        let descriptionText = scrollableText.staticTexts["Scrollable Text"]
        XCTAssert(descriptionText.exists)
        XCTAssertEqual(descriptionText.label, expectedDescription)
    }
    
    
    func testNoDescriptionVideoView() async throws {
        try XCTSkipIf(Self.skipVideoTestsOnCI, "Skipping test due to an issue loading videos from the CI system; should be run locally.")
        
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        app.goTo(tab: "Education")
        
        let thumbnailOverlay = app.staticTexts["Thumbnail Overlay Title: No Description"]
        XCTAssert(thumbnailOverlay.waitForExistence(timeout: 0.5))
        
        thumbnailOverlay.tap()
        
        // Validate navigation bar
        XCTAssert(app.buttons["Education"].waitForExistence(timeout: 2))
        
        let expectedNavigationTitle = app.navigationBars["No Description"]
        XCTAssert(expectedNavigationTitle.exists)
        
        // Validate video player
        XCTAssert(app.staticTexts["How to Use the ENGAGE-HF App!"].waitForExistence(timeout: 2))
        XCTAssert(app.links["Education For Patients By Dr Zahra Azizi, MD, MSc"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].waitForExistence(timeout: 2))
        XCTAssert(app.buttons["Play video"].isHittable)
        
        // Make sure there's no description
        XCTAssertFalse(app.scrollViews["Video Description: No Description"].exists)
    }
    
    func testSectionExtension() async throws {
        try XCTSkipIf(Self.skipVideoTestsOnCI, "Skipping test due to an issue loading videos from the CI system; should be run locally.")
        
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        app.goTo(tab: "Education")
        
        let sectionHeader = app.staticTexts["ENGAGE-HF Application"]
        
        XCTAssert(sectionHeader.waitForExistence(timeout: 0.5))
        XCTAssert(app.images["Thumbnail Image: y2ziZVWossE"].waitForExistence(timeout: 0.5))
        
        sectionHeader.tap()
        
        XCTAssertFalse(app.images["Thumbnail Image: y2ziZVWossE"].waitForExistence(timeout: 0.5))
        XCTAssert(sectionHeader.waitForExistence(timeout: 0.5))
        
        sectionHeader.tap()
        
        XCTAssert(sectionHeader.waitForExistence(timeout: 0.5))
        XCTAssert(app.images["Thumbnail Image: y2ziZVWossE"].waitForExistence(timeout: 0.5))
    }
    
    func testThumbnailsAppear() async throws {
        try XCTSkipIf(Self.skipVideoTestsOnCI, "Skipping test due to an issue loading videos from the CI system; should be run locally.")
        
        let app = XCUIApplication()
        
        _ = app.staticTexts["Home"].waitForExistence(timeout: 5)
        
        app.goTo(tab: "Education")
        
        let videoSection = app.otherElements["Video Section: ENGAGE-HF Application"]
        XCTAssert(videoSection.exists)
        
        let sectionSubComponents = videoSection.descendants(matching: .any)
        
        
        let shortDescription = """
        Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
        In this video, we’ll walk you through the installation process, from downloading the app to setting \
        it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
        pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
        first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
        Watch now to get the most out of your app and start monitoring your health with ease!
        """
        
        let longDescription = """
        Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
        In this video, we’ll walk you through the installation process, from downloading the app to setting \
        it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
        pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
        first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
        Watch now to get the most out of your app and start monitoring your health with ease!
        
        ENGAGE-HF features seemless bluetooth connectivity that allows you to pair your devices and take \
        measurements without ever leaving the app. Simply set your device to pair-mode, and ENGAGE-HF will \
        automatically connect with the device and ask if you would like to pair. Then, whenever you take a \
        measurement, that measurement will automatically show up on the app!
        """
        
        try validateVideoCard(sectionSubComponents, videoTitle: "No Description", youtubeId: "y2ziZVWossE")
        try validateVideoCard(sectionSubComponents, videoTitle: "Short Description", videoDescription: shortDescription, youtubeId: "XfgcXkq61k0")
        try validateVideoCard(sectionSubComponents, videoTitle: "Long Description", videoDescription: longDescription, youtubeId: "VUImvk3CNik")
    }
    
    
    private func validateVideoCard(
        _ sectionHierarchy: XCUIElementQuery,
        videoTitle: String,
        videoDescription: String? = nil,
        youtubeId: String = "y2ziZVWossE"
    ) throws {
        let thumbnail = sectionHierarchy["Thumbnail Image: \(youtubeId)"]
        XCTAssert(thumbnail.waitForExistence(timeout: 1.0), "No thumbnail found for video with id \(youtubeId)")
        
        let thumbnailTitle = sectionHierarchy["Thumbnail Overlay Title: \(videoTitle)"]
        XCTAssert(thumbnailTitle.waitForExistence(timeout: 1.0), "No title overlay found for video: \(videoTitle)")
        XCTAssertEqual(thumbnailTitle.label, videoTitle)
        
        let thumbnailDescription = sectionHierarchy["Thumbnail Overlay Description: \(videoTitle)"]
        if let videoDescription {
            XCTAssert(thumbnailDescription.waitForExistence(timeout: 1.0), "No description over found for video with description (\(videoTitle)).")
            XCTAssertEqual(thumbnailDescription.label, videoDescription)
        } else {
            XCTAssertFalse(thumbnailDescription.waitForExistence(timeout: 1.0), "Description overlay found for video with no description (\(videoTitle)).")
        }
    }
}
