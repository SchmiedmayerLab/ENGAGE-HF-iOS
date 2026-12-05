//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct ColorLegend: View {
    var body: some View {
        ExpandableSection {
            LegendEntries()
        } header: {
            Text("Legend")
                .padding(.horizontal, -16)
        }
    }
}


#Preview {
    List {
        ColorLegend()
    }
}
