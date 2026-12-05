//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2024 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest


extension XCUIApplication {
    /// Tries to navigate to a tab by clicking on a button in the current view with label "id", and verifies the correct arrival by looking for a header with label "header" or "id" if no header given.
    func goTo(tab tabName: String, header: String? = nil) {
        func navigateToTab() {
            // The floating tab bar on iPad exposes each tab twice, and only one of the two can be tapped.
            let tabs = buttons.matching(NSPredicate(format: "label == %@", tabName))
            tabs.firstMatch.assertExists("No button found for tab \(tabName)")
            if !tabs.allElementsBoundByIndex.contains(where: \.isHittable) {
                let hittable = NSPredicate { _, _ in tabs.allElementsBoundByIndex.contains(where: \.isHittable) }
                // A system alert can cover the tab bar until the next interaction dismisses it, and the second
                // attempt below then reaches the tab, so a timeout here is not a failure.
                _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: hittable, object: nil)], timeout: 5)
            }
            let tab = tabs.allElementsBoundByIndex.first(where: \.isHittable) ?? tabs.firstMatch
            tab.tap()
            swipeDown()
        }
        
        navigateToTab()
        
        guard !staticTexts[header ?? tabName].waitForExistence(timeout: 2.0) else {
            return
        }
        
        navigateToTab()
        
        staticTexts[header ?? tabName].assertExists()
    }
    
    func goToHeartHealth(segment: String, header: String) {
        goTo(tab: "Heart Health")
        
        buttons[segment].assertExists("No button found for segment \(segment)")
        buttons[segment].tap()
        
        staticTexts["About \(header)"].swipeDown()
        staticTexts[header].assertExists()
    }
}
