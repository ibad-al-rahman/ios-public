//
//  Appearance.swift
//  IbadDesign
//
//  Navigation bar titles, tab bar labels and segmented controls are drawn by
//  UIKit, so the SwiftUI `.font` environment never reaches them. This points
//  their appearance proxies at the `.text` face.
//

import SwiftUI
import UIKit

extension IbadDesign {
    /// Registers the fonts and applies the `.text` face to the UIKit-drawn
    /// chrome. Call once at startup, before any view is created.
    @MainActor
    public static func applyAppearance() {
        registerFonts()

        let navigationBar = UINavigationBar.appearance()
        navigationBar.largeTitleTextAttributes = [
            .font: uiFont(size: 34, weight: .bold, relativeTo: .largeTitle),
        ]
        navigationBar.titleTextAttributes = [
            .font: uiFont(size: 17, weight: .semibold, relativeTo: .headline),
        ]

        UITabBarItem.appearance().setTitleTextAttributes(
            [.font: uiFont(size: 10, weight: .medium, relativeTo: .caption2)],
            for: .normal
        )

        let segmented = UISegmentedControl.appearance()
        segmented.setTitleTextAttributes(
            [.font: uiFont(size: 13, weight: .medium, relativeTo: .footnote)],
            for: .normal
        )
        segmented.setTitleTextAttributes(
            [.font: uiFont(size: 13, weight: .semibold, relativeTo: .footnote)],
            for: .selected
        )
    }

    /// The `.text` face as a `UIFont`, scaled for the current Dynamic Type
    /// setting at the time of the call.
    private static func uiFont(
        size: CGFloat,
        weight: Font.Weight,
        relativeTo style: UIFont.TextStyle
    ) -> UIFont {
        guard
            let name = FontFamily.text.faceName(for: weight),
            let font = UIFont(name: name, size: size)
        else {
            assertionFailure("IbadDesign: the .text face is not registered")
            return .systemFont(ofSize: size)
        }
        return UIFontMetrics(forTextStyle: style).scaledFont(for: font)
    }
}
