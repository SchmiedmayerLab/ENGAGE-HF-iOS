//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct Education: View {
    private struct Destination: View {
        let selection: NavigationManager.VideoSelection
        @Binding var playback: VideoPlayback?
        /// Shown beside the library rather than pushed, so the title is part of the content.
        var isPane = false
        @Environment(NavigationManager.self) private var navigationManager

        var body: some View {
            Group {
                if let playback, playback.selection == selection {
                    VideoView(playback: playback, showsTitle: isPane)
                } else if isPane {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ProgressView()
                        .navigationTitle(selection.video.title)
                }
            }
            .onChange(of: navigationManager.selectedTab == .education ? selection : nil, initial: true) { _, selected in
                guard let selected, playback?.selection != selected else {
                    return
                }
                playback?.stop()
                playback = VideoPlayback(selection: selected)
            }
        }
    }

    @Binding var presentingAccount: Bool
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var playback: VideoPlayback?
    @Environment(VideoManager.self) private var videoManager
    @Environment(NavigationManager.self) private var navigationManager
    
    
    var body: some View {
        @Bindable var navigationManager = navigationManager
        Group {
            if usesColumns {
                // One navigation stack with two panes, so the title and Account sit where they do on the other tabs.
                NavigationStack {
                    FoldAwareColumns(spacing: 0, leadingFraction: 0.36) {
                        library
                            .environment(\.showsVideoSelection, true)
                    } trailing: {
                        if let selection = navigationManager.educationPath.last {
                            Destination(selection: selection, playback: $playback, isPane: true)
                        } else {
                            ContentUnavailableView("Select a Video", systemImage: "play.rectangle")
                        }
                    }
                    .navigationTitle("Education")
                    .toolbar { accountToolbar }
                    .background(Color(.systemGroupedBackground))
                }
                .onChange(of: firstVideo, initial: true) { preselectFirstVideo() }
                .onChange(of: navigationManager.educationPath.isEmpty) { preselectFirstVideo() }
            } else {
                NavigationStack(path: $navigationManager.educationPath) {
                    library
                        .navigationTitle("Education")
                        .toolbar { accountToolbar }
                        .navigationDestination(for: NavigationManager.VideoSelection.self) { selection in
                            Destination(selection: selection, playback: $playback)
                        }
                }
            }
        }
        .onChange(of: usesColumns) { _, usesColumns in
            guard !usesColumns, navigationManager.educationSelectionIsAutomatic else {
                return
            }
            navigationManager.educationPath.removeAll()
            navigationManager.educationSelectionIsAutomatic = false
        }
        .onChange(of: navigationManager.selectedTab == .education && !navigationManager.educationPath.isEmpty) { _, isShowingVideo in
            guard !isShowingVideo else {
                return
            }
            playback?.stop()
            playback = nil
        }
    }


    private var usesColumns: Bool {
        horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize && !collections.isEmpty
    }

    /// The first video of the first section, in the library's order.
    private var firstVideo: NavigationManager.VideoSelection? {
        guard let collection = collections.min(by: { $0.orderIndex < $1.orderIndex }),
              let video = collection.videos.min(by: { $0.orderIndex < $1.orderIndex }) else {
            return nil
        }
        return NavigationManager.VideoSelection(sectionId: collection.id, video: video)
    }

    private var collections: [VideoCollection] {
        videoManager.videoCollections.filter { !$0.videos.isEmpty }
    }

    private var library: some View {
        Group {
            if collections.isEmpty {
                ContentUnavailableView(
                    "No Educational Videos",
                    systemImage: "video.slash",
                    description: Text("There are currently no educational videos available.")
                )
                .background(Color(.systemGroupedBackground))
            } else {
                VideoList(videoCollections: collections)
            }
        }
        .accessibilityIdentifier("Video List")
    }

    @ToolbarContentBuilder private var accountToolbar: some ToolbarContent {
        if AccountButton.shouldDisplay {
            ToolbarItem(placement: .topBarTrailing) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }

    /// Shows the first video beside the library on wide layouts until the participant chooses one.
    private func preselectFirstVideo() {
        guard usesColumns, navigationManager.educationPath.isEmpty, let firstVideo else {
            return
        }
        navigationManager.educationPath = [firstVideo]
        navigationManager.educationSelectionIsAutomatic = true
    }
}


extension EnvironmentValues {
    /// Whether the video library highlights the selected video, which it does when the video is shown beside it.
    @Entry var showsVideoSelection = false
}


#if DEBUG
#Preview {
    Education(presentingAccount: .constant(false))
        .previewWith(standard: ENGAGEHFStandard()) {
            VideoManager()
            NavigationManager()
        }
}
#endif
