//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// Arranges views as square tiles in rows of `columns`, up to `maxTileHeight` tall.
///
/// Views in an incomplete last row share its width at the same height, so three tiles in two columns
/// show two squares with the third spanning the row below. Tiles grow taller when their content needs it.
struct VitalsTileLayout: Layout {
    let columns: Int
    let spacing: CGFloat
    let maxTileHeight: CGFloat


    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let idealTile = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let width = proposal.width ?? idealTile * CGFloat(columns) + spacing * CGFloat(columns - 1)
        let rows = (subviews.count + columns - 1) / columns
        let height = tileHeight(for: width, subviews: subviews) * CGFloat(rows) + spacing * CGFloat(max(rows - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let height = tileHeight(for: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            let row = index / columns
            let width = tileWidth(for: bounds.width, itemsInRow: min(columns, subviews.count - row * columns))
            let origin = CGPoint(
                x: bounds.minX + CGFloat(index % columns) * (width + spacing),
                y: bounds.minY + CGFloat(row) * (height + spacing)
            )
            subview.place(at: origin, proposal: ProposedViewSize(width: width, height: height))
        }
    }

    private func tileWidth(for width: CGFloat, itemsInRow: Int) -> CGFloat {
        max((width - spacing * CGFloat(itemsInRow - 1)) / CGFloat(itemsInRow), 0)
    }

    private func tileHeight(for width: CGFloat, subviews: Subviews) -> CGFloat {
        let tileWidth = tileWidth(for: width, itemsInRow: columns)
        let content = subviews.map { $0.sizeThatFits(ProposedViewSize(width: tileWidth, height: nil)).height }.max() ?? 0
        return max(min(tileWidth, maxTileHeight), content)
    }
}
