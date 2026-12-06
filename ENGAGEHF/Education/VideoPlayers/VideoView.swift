//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import GroveViews
import SwiftUI


private struct PushedTitle: ViewModifier {
    let title: String
    let isPushed: Bool

    func body(content: Content) -> some View {
        if isPushed {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}


struct VideoView: View {
    let playback: VideoPlayback
    /// Shows the title above the video when the view is a pane beside the library instead of a pushed screen.
    var showsTitle = false
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var video: Video { playback.selection.video }
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if showsTitle {
                Text(video.title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("Video Pane Title")
            }
            VideoPlayer(playback: playback)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                // With enough height the player takes the full width first and the description scrolls below it;
                // on short screens, such as an iPhone in landscape, both share the height so the description stays visible.
                .frame(maxWidth: .infinity)
                .layoutPriority(verticalSizeClass == .compact ? 0 : 1)
#if DEBUG
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(playback.accessibilityID)
#endif
            if let description = video.description, !description.isEmpty {
                ScrollableText(description) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.systemBackground))
                }
                    .accessibilityIdentifier("Video Description: \(video.title)")
            }
            Spacer()
        }
            .systemHorizontalMargins()
            .padding(.top)
            .background(Color(.systemGroupedBackground))
            .modifier(PushedTitle(title: video.title, isPushed: !showsTitle))
    }
}


#if DEBUG
#Preview("Small Text") {
    struct VideoViewPreviewWrapper: View {
        private let previewVideo = Video(
            title: "How to Install the App and Connet Omron Device",
            youtubeId: "y2ziZVWossE",
            orderIndex: 1,
            description: """
            Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
            In this video, we’ll walk you through the installation process, from downloading the app to setting \
            it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
            pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
            first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
            Watch now to get the most out of your app and start monitoring your health with ease!
            """
        )
        
        
        var body: some View {
            NavigationStack {
                NavigationLink {
                    VideoView(playback: VideoPlayback(selection: .init(sectionId: nil, video: previewVideo)))
                } label: {
                    Text(verbatim: "Tap Here")
                }
            }
        }
    }
    
    return VideoViewPreviewWrapper()
        .previewWith(standard: ENGAGEHFStandard()) {
            NavigationManager()
        }
}

#Preview("Massive Text") {
    struct VideoViewPreviewWrapper: View {
        private let previewVideo = Video(
            title: "How to Install the App and Connet Omron Device",
            youtubeId: "y2ziZVWossE",
            orderIndex: 1,
            description: """
            Welcome to our step-by-step guide on getting started with our app and connecting your Omron devices! \
            In this video, we’ll walk you through the installation process, from downloading the app to setting \
            it up on your device. You'll learn how to seamlessly connect your Omron weight scales and blood \
            pressure cuffs, ensuring your health data is accurately tracked and monitored. Whether you’re a \
            first-time user or need a refresher, this tutorial will make the process easy and straightforward. \
            Watch now to get the most out of your app and start monitoring your health with ease!
                                        
            ENGAGE-HF features seemless bluetooth connectivity that allows you to pair your devices and take \
            measurements without ever leaving the app. Simply set your device to pair-mode, and ENGAGE-HF will \
            automatically connect with the device and ask if you would like to pair.
            """
        )
        
        
        var body: some View {
            NavigationStack {
                NavigationLink {
                    VideoView(playback: VideoPlayback(selection: .init(sectionId: nil, video: previewVideo)))
                } label: {
                    Text(verbatim: "Tap Here")
                }
            }
        }
    }
    
    return VideoViewPreviewWrapper()
        .previewWith(standard: ENGAGEHFStandard()) {
            NavigationManager()
        }
}
#endif
