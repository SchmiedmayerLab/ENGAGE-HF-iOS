//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct LegendEntries: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(RecommendationStyle.allCases, id: \.self) { style in
                ColorKeyEntryView(style: style)
            }
        }
    }
}
