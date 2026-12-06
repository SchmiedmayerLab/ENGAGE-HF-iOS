//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct ColorKeyEntryView: View {
    let style: RecommendationStyle

    var body: some View {
        HStack {
            Circle()
                .fill(style.color)
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(style.localizedInterpretation)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
