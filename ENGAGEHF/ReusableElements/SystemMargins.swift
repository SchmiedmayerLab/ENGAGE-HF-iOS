//
// This source file is part of the ENGAGE-HF iOS open-source project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI
import UIKit


@MainActor
private enum SystemLayoutMargin {
    static var value: CGFloat {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        return root?.systemMinimumLayoutMargins.leading ?? 16
    }
}


private struct SystemHorizontalMargins: ViewModifier {
    /// The system margin, read again whenever the available width changes, for example on rotation or when iPhone Duo folds.
    @State private var margin = SystemLayoutMargin.value

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, margin)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { _ in margin = SystemLayoutMargin.value }
    }
}


private struct TrailingMarginBesideRail: ViewModifier {
    /// The width of a trailing rail, or nil without one.
    @State private var railWidth: CGFloat?

    // A rail insets one side only; the symmetric insets of an iPhone in landscape need no extra margin.
    nonisolated private static func railWidth(_ proxy: GeometryProxy) -> CGFloat? {
        let insets = proxy.safeAreaInsets
        return insets.trailing > insets.leading ? insets.trailing : nil
    }

    func body(content: Content) -> some View {
        // Content margins replace the safe area on that edge, so the rail's width is part of the margin; nil keeps the default.
        content
            .contentMargins(.trailing, railWidth.map { $0 + SystemLayoutMargin.value }, for: .scrollContent)
            .onGeometryChange(for: CGFloat?.self, of: Self.railWidth) { railWidth = $0 }
    }
}


extension View {
    /// Insets scrolling content horizontally by the system's layout margin, the inset of large titles and lists.
    ///
    /// The margin depends on the display, for example 16 points on most iPhones and 20 points on wider displays.
    func systemHorizontalMargins() -> some View {
        modifier(SystemHorizontalMargins())
    }

    /// Keeps a list's rows the system margin away from a trailing control rail, such as the one on iPhone Duo.
    ///
    /// Lists place their rows at the safe area edge when a rail occupies the trailing side; scrolling content elsewhere keeps the
    /// layout margin there too.
    func systemTrailingMarginBesideRail() -> some View {
        modifier(TrailingMarginBesideRail())
    }
}
