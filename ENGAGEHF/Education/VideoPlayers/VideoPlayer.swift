//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import GroveViews
import SwiftUI


struct VideoPlayer: View {
    @Bindable var playback: VideoPlayback

    var body: some View {
        WebView(playback: playback)
            .id(ObjectIdentifier(playback))
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if playback.viewState == .processing {
                    ZStack {
                        ThumbnailView(youtubeId: playback.selection.video.youtubeId, aspectRatio: CGSize(width: 16, height: 9))
                        ProgressView()
                            .tint(.gray)
                    }
                        .opacity(0.75)
                        .transition(.opacity)
                }
            }
            .animation(.default, value: playback.viewState)
            .viewStateAlert(state: $playback.viewState)
    }
}
