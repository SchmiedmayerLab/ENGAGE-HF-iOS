//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct VideoList: View {
    let videoCollections: [VideoCollection]
    
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(videoCollections.sorted(by: { $0.orderIndex < $1.orderIndex })) { videoCollection in
                    StudyApplicationListCard {
                        VideoListSection(
                            sectionId: videoCollection.id,
                            title: videoCollection.title,
                            subtitle: videoCollection.description,
                            videos: videoCollection.videos
                        )
                    }
                        .accessibilityIdentifier("Video Section: \(videoCollection.title)")
                }
            }
                .systemHorizontalMargins()
                .padding(.vertical)
        }
            .background(Color(.systemGroupedBackground))
    }
}


#if DEBUG
#Preview {
    VideoList(
        videoCollections: [
            VideoCollection(
                context: VideoCollectionContext(
                    title: "ENGAGE-HF Application",
                    description: "Helpful videos on the ENGAGE-HF mobile application.",
                    orderIndex: 1
                ),
                videos: [Video(title: "Welcome Video", youtubeId: "y2ziZVWossE", orderIndex: 1)]
            )
        ]
    )
        .previewWith(standard: ENGAGEHFStandard()) {
            NavigationManager()
        }
}
#endif
