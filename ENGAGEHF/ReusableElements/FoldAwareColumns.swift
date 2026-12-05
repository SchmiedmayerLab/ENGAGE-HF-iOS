//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


private struct FoldColumnsLayout: Layout {
    let spacing: CGFloat
    let leadingFraction: CGFloat
    let fold: ClosedRange<CGFloat>?


    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.reduce(spacing, +)
        let columns = columns(for: width)
        let height = proposal.height ?? zip(subviews, [columns.leading, columns.trailing])
            .map { subview, column in subview.sizeThatFits(ProposedViewSize(width: column.width, height: nil)).height }
            .max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columns(for: bounds.width)
        for (subview, column) in zip(subviews, [columns.leading, columns.trailing]) {
            subview.place(
                at: CGPoint(x: bounds.minX + column.minX, y: bounds.minY),
                // A bounded height reaches the columns, so scrolling columns fill it.
                proposal: ProposedViewSize(width: column.width, height: proposal.height)
            )
        }
    }

    private func columns(for width: CGFloat) -> (leading: (minX: CGFloat, width: CGFloat), trailing: (minX: CGFloat, width: CGFloat)) {
        if let fold, fold.lowerBound > 0, fold.upperBound < width {
            return ((0, fold.lowerBound), (fold.upperBound, width - fold.upperBound))
        }
        let leading = max((width - spacing) * leadingFraction, 0)
        return ((0, leading), (leading + spacing, max(width - spacing - leading, 0)))
    }
}


/// Two columns side by side that keep clear of a vertical fold.
///
/// While a device is folded like a book, each column stays within its own region and the space around the fold follows the
/// system's margins for it. Without an active fold, the leading column takes `leadingFraction` of the width.
struct FoldAwareColumns<Leading: View, Trailing: View>: View {
    private let spacing: CGFloat
    private let leadingFraction: CGFloat
    private let leading: Leading
    private let trailing: Trailing
    @State private var fold: ClosedRange<CGFloat>?


    var body: some View {
        FoldColumnsLayout(spacing: spacing, leadingFraction: leadingFraction, fold: fold) {
            leading
            trailing
        }
        .onGeometryChange(for: ClosedRange<CGFloat>?.self) { proxy in
            verticalFold(in: proxy, spacing: spacing)
        } action: { fold = $0 }
    }


    init(
        spacing: CGFloat,
        leadingFraction: CGFloat = 0.5,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.spacing = spacing
        self.leadingFraction = leadingFraction
        self.leading = leading()
        self.trailing = trailing()
    }
}


/// The horizontal extent of an active vertical fold, including the space to keep around it, in the proxy's coordinates.
///
/// iPhone Duo reports its fold as a division region while it is folded like a book; the region is inactive when flat.
nonisolated func verticalFold(in proxy: GeometryProxy, spacing: CGFloat = 0) -> ClosedRange<CGFloat>? {
    #if canImport(SwiftUI, _version: 8.1)
    if #available(iOS 27.1, *) {
        let divisions = proxy.reservedRegions(kind: .division)
        if let region = divisions.first(where: { $0.frame.height > $0.frame.width }) {
            let lower = region.frame.minX - max(region.margins.leading, spacing / 2)
            let upper = region.frame.maxX + max(region.margins.trailing, spacing / 2)
            return lower...upper
        }
    }
    #endif
    return nil
}
