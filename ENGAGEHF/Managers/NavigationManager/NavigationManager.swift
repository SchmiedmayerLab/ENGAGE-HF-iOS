//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import Grove
import GroveAccount
import OSLog
import SwiftUI


/// Navigation Manager
///
/// Wraps an environment accessible and observable stack for use in navigating between views
@Observable
final class NavigationManager: Manager, @unchecked Sendable {
    struct VideoSelection: Hashable {
        // periphery:ignore - Read through the synthesized Hashable conformance, so the same video in two sections is selected separately.
        let sectionId: String?
        let video: Video
    }

    @ObservationIgnored @Dependency(AccountNotifications.self) private var accountNotifications: AccountNotifications?
    @ObservationIgnored @Dependency(VideoManager.self) private var videoManager: VideoManager?

    @Application(\.logger) @ObservationIgnored private var logger
    
    var educationPath: [VideoSelection] = []
    /// Whether the app chose the selected video for a wide layout; such a selection is not carried into the compact layout.
    var educationSelectionIsAutomatic = false
    var medicationsPath = NavigationPath()
    var heartHealthPath = NavigationPath()
    var homePath = NavigationPath()
    
    var requestedVitalHistory: GraphSelection?
    var heartHealthVitalSelection: GraphSelection = .symptoms
    var selectedTab: HomeView.Tabs = .home
    var questionnaireId: String?
    var showHealthSummary = false

    private var notificationTask: Task<Void, Never>?
    
    
    init() {}
    
    
    // On sign in, reinitialize to an empty navigation path
    func configure() {
        guard let accountNotifications else {
            guard FeatureFlags.disableFirebase else {
                preconditionFailure("Expected account notifications to be available.")
            }
            return
        }
        notificationTask = Task.detached { [weak self] in
            for await event in accountNotifications.events {
                guard let self else {
                    return
                }
                guard event.newEnrolledAccountDetails != nil else {
                    continue
                }

                refreshContent()
            }
        }
    }
    
    func refreshContent() {
        logger.debug("Reinitializing navigation path.")

        educationPath.removeAll()
        educationSelectionIsAutomatic = false
        medicationsPath = NavigationPath()
        heartHealthPath = NavigationPath()
        homePath = NavigationPath()

        requestedVitalHistory = nil
        heartHealthVitalSelection = .symptoms
        questionnaireId = nil
        showHealthSummary = false
        selectedTab = .home
    }
    
    
    func execute(_ messageAction: MessageAction) async -> Bool {
        self.logger.debug("Executing message action: \(messageAction.encodingString ?? "unknown")")
        
        switch messageAction {
        case let .playVideo(sectionId, videoId):
            let matchingVideo = videoManager?
                .videoCollections
                .filter { $0.id == sectionId }
                .flatMap { $0.videos.filter { $0.id == videoId } }
                .first
            
            guard let matchingVideo else {
                self.logger.debug("No matching video found. sectionId: \(sectionId), videoId: \(videoId)")
                return false
            }
        
            educationPath = [VideoSelection(sectionId: sectionId, video: matchingVideo)]
            educationSelectionIsAutomatic = false
            switchHomeTab(to: .education)
            
        case .showMedications:
            self.switchHomeTab(to: .medications)
        case .showHeartHealth:
            self.switchHomeTab(to: .heart)
        case let .completeQuestionnaire(questionnaireId):
            self.questionnaireId = questionnaireId
        case .showHealthSummary:
            self.showHealthSummary = true
        default:
            return false
        }
        
        return true
    }
    
    func showVital(_ vital: GraphSelection) {
        heartHealthVitalSelection = vital
        requestedVitalHistory = vital
        selectedTab = .heart
    }

    func switchHomeTab(to newTab: HomeView.Tabs) {
        self.selectedTab = newTab
    }

    deinit {
        notificationTask?.cancel()
    }
}
