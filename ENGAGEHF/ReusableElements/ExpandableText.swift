//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct ExpandableText: View {
    let text: String
    let lineLimit: Int
    var onShowMore: (() -> Void)?
    
    @ScaledMetric private var spacing: CGFloat = 4
    @State private var isExpanded = false
    @State private var isTruncated = false
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(text)
                .lineLimit(isExpanded ? nil : lineLimit)
                .background { truncationMeasurement }
                
            if isTruncated {
                if let onShowMore {
                    Button("Show more", action: onShowMore)
                } else {
                    ShowMoreButton(isExpanded: $isExpanded)
                }
            }
        }
            .multilineTextAlignment(.leading)
            .onDisappear { isExpanded = false }
    }
    
    
    private var truncationMeasurement: some View {
        Text(text)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .background {
                GeometryReader { collapsed in
                    let collapsedHeight = collapsed.size.height
                    Text(text)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .onGeometryChange(for: Bool.self) { full in
                            full.size.height > collapsedHeight
                        } action: { isTruncated = $0 }
                }
            }
            .hidden()
            .accessibilityHidden(true)
    }
}


#Preview {
    let sampleText = "Your dose of XXX was changed. You can review medication information in the Education Page."
    return ExpandableText(text: sampleText, lineLimit: 1)
}
