//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Grove
import SwiftUI


struct VideoListSection: View {
    private struct Header: View {
        let title: String
        let subtitle: String
        @Binding var isExpanded: Bool
        
        
        var body: some View {
            HStack {
                VStack(alignment: .leading) {
                    Text(title)
                        .font(.headline.bold())
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.primary.opacity(0.5))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.accent)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .accessibilityLabel("Section Expander")
            }
                .asButton {
                    withAnimation {
                        isExpanded.toggle()
                    }
                }
        }
    }
    
    
    let sectionId: String?
    let title: String
    let subtitle: String
    let videos: [Video]
    
    @Environment(NavigationManager.self) private var navigationManager
    @Environment(\.showsVideoSelection) private var isSelectable
    @State private var isExpanded = true
    
    
    var body: some View {
        LazyVStack(spacing: 12) {
            Header(title: title, subtitle: subtitle, isExpanded: $isExpanded)
            
            ZStack {
                if isExpanded {
                    LazyVStack(spacing: 12) {
                        ForEach(videos.sorted(by: { $0.orderIndex < $1.orderIndex })) { video in
                            let selection = NavigationManager.VideoSelection(sectionId: sectionId, video: video)
                            let isSelected = navigationManager.educationPath.last == selection
                            EducationalVideoCard(video: video)
                                // Selection matches the medication list: a tinted rounded fill around the card, without an outline.
                                .padding(isSelectable ? 6 : 0)
                                .background(
                                    isSelectable && isSelected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear),
                                    in: .rect(cornerRadius: 14)
                                )
                                .padding(.horizontal, isSelectable ? -6 : 0)
                                .asButton {
                                    navigationManager.educationPath = [selection]
                                    navigationManager.educationSelectionIsAutomatic = false
                                }
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                }
            }
                .frame(maxWidth: .infinity)
        }
    }
}


#if DEBUG
#Preview("Welcome Video") {
    ScrollView {
        LazyVStack(spacing: 12) {
            VideoListSection(
                sectionId: nil,
                title: "ENGAGE-HF Application",
                subtitle: "Helpful videos on the ENGAGE-HF mobile application.",
                videos: [Video(title: "Welcome Video", youtubeId: "y2ziZVWossE", orderIndex: 1)]
            )
        }
    }
        .previewWith(standard: ENGAGEHFStandard()) {
            NavigationManager()
        }
}

#Preview("Invalid Video") {
    ScrollView {
        LazyVStack(spacing: 12) {
            VideoListSection(
                sectionId: nil,
                title: "ENGAGE-HF Application",
                subtitle: "Helpful videos on the ENGAGE-HF mobile application.",
                videos: [Video(title: "Welcome Video", youtubeId: "1", orderIndex: 1)]
            )
        }
    }
        .previewWith(standard: ENGAGEHFStandard()) {
            NavigationManager()
        }
}
#endif
