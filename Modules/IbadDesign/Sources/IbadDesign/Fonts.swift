//
//  Fonts.swift
//  IbadDesign
//
//  Font-family tokens plus a size scale. Views compose a family, a size, and a
//  weight rather than reaching for `Font.custom(...)` / `Font.system(...)`
//  directly, so the typeface decisions live in one place.
//
//  Requires `IbadDesign.registerFonts()` to have been called at startup for the
//  `.quranic`, `.text` and `.arabic` families to resolve.
//

import Foundation
import SwiftUI

/// A typeface family exposed by the design system.
public enum FontFamily: Sendable {
    /// The KFGQPC Uthman Taha Naskh face — the proper Uthmanic script for
    /// Quranic verses and Arabic numerals.
    case quranic
    /// The app's UI face: Noto Sans, or Noto Naskh Arabic when the app runs in
    /// Arabic. Use this for all interface text.
    case text
    /// Noto Naskh Arabic whatever the app's language, for Arabic content that
    /// is not Quranic (adhkar, duaas).
    case arabic
    /// The platform system font. Reserve this for SF Symbols and the system's
    /// rounded/serif designs.
    case system
}

/// The design system's type scale. Each token carries a point size and the
/// text style it grows with under Dynamic Type. The sizes match Apple's text
/// styles at the default content size. Only the tokens currently used by the
/// app are listed — extend deliberately.
public enum TypeScale: Sendable {
    case largeTitle
    case title2
    case title3
    case headline
    case body
    case subheadline
    case footnote
    case caption
    case caption2
    /// Quranic / adhkar body text.
    case verse
    /// The large repetition counter.
    case counter

    /// The point size at the default Dynamic Type setting.
    public var size: CGFloat {
        switch self {
        case .largeTitle: 34
        case .title2: 22
        case .title3: 20
        case .headline: 17
        case .body: 17
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        case .verse: 22
        case .counter: 72
        }
    }

    /// The text style this token scales relative to.
    public var textStyle: Font.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .body: .body
        case .subheadline: .subheadline
        case .footnote: .footnote
        case .caption: .caption
        case .caption2: .caption2
        case .verse: .title2
        case .counter: .largeTitle
        }
    }

    /// The weight used when a call site doesn't pick one. Headline is
    /// semibold, as the system `.headline` style is.
    public var defaultWeight: Font.Weight {
        self == .headline ? .semibold : .regular
    }
}

extension Font {
    /// Builds a font from a family, a size, and a weight.
    ///
    /// - Parameters:
    ///   - family: the typeface family.
    ///   - size: the point size. Custom families scale it relative to body
    ///     under Dynamic Type; `.system` keeps it fixed.
    ///   - weight: the desired weight. Custom families only ship some cuts, so
    ///     the weight snaps to the nearest face (see `FontFamily.faceName`).
    ///   - design: the system font design (ignored for custom families).
    public static func ibad(
        _ family: FontFamily,
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default
    ) -> Font {
        guard let name = family.faceName(for: weight) else {
            return .system(size: size, weight: weight, design: design)
        }
        return .custom(name, size: size)
    }

    /// Builds a font from a family and a scale token. The font grows with the
    /// token's text style under Dynamic Type.
    public static func ibad(
        _ family: FontFamily,
        _ scale: TypeScale,
        weight: Font.Weight? = nil,
        design: Font.Design = .default
    ) -> Font {
        let weight = weight ?? scale.defaultWeight
        guard let name = family.faceName(for: weight) else {
            return .system(size: scale.size, weight: weight, design: design)
        }
        return .custom(name, size: scale.size, relativeTo: scale.textStyle)
    }

    /// The UI face (`.text`) at a scale token.
    public static func text(_ scale: TypeScale, weight: Font.Weight? = nil) -> Font {
        ibad(.text, scale, weight: weight)
    }

    /// The Noto Naskh Arabic face (`.arabic`) at a scale token.
    public static func arabic(_ scale: TypeScale, weight: Font.Weight? = nil) -> Font {
        ibad(.arabic, scale, weight: weight)
    }

    /// The Quranic (KFGQPC) face at an explicit size.
    public static func quranic(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        ibad(.quranic, size: size, weight: weight)
    }

    /// The Quranic (KFGQPC) face at a scale token.
    public static func quranic(_ scale: TypeScale, weight: Font.Weight = .regular) -> Font {
        ibad(.quranic, scale, weight: weight)
    }
}

extension FontFamily {
    /// The PostScript name of the registered face for `weight`, or `nil` for
    /// `.system`. `.text` follows the app's interface language.
    func faceName(for weight: Font.Weight) -> String? {
        faceName(for: weight, arabicInterface: IbadDesign.usesArabicInterface)
    }

    /// The PostScript name of the registered face for `weight`, given whether
    /// the interface is Arabic. Weights snap to the shipped cuts: KFGQPC has
    /// regular and bold (semibold and heavier → bold); Noto has regular,
    /// medium, semibold and bold (lighter → regular, heavier → bold).
    func faceName(for weight: Font.Weight, arabicInterface: Bool) -> String? {
        typealias Name = IbadDesign.FontName
        switch self {
        case .system:
            return nil
        case .quranic:
            return weight.isBoldish ? Name.quranicBold : Name.quranicRegular
        case .text where arabicInterface, .arabic:
            switch weight.notoCut {
            case .regular: return Name.arabicRegular
            case .medium: return Name.arabicMedium
            case .semibold: return Name.arabicSemibold
            case .bold: return Name.arabicBold
            }
        case .text:
            switch weight.notoCut {
            case .regular: return Name.textRegular
            case .medium: return Name.textMedium
            case .semibold: return Name.textSemibold
            case .bold: return Name.textBold
            }
        }
    }
}

extension IbadDesign {
    /// Whether the app's interface is running in Arabic, which decides the face
    /// `.text` uses. The interface language is fixed for the life of the
    /// process (changing it in Settings relaunches the app).
    static let usesArabicInterface: Bool =
        Bundle.main.preferredLocalizations.first?.hasPrefix("ar") == true
}

/// The Noto cuts bundled with the design system.
private enum NotoCut {
    case regular, medium, semibold, bold
}

extension Font.Weight {
    /// Whether this weight should fold onto the bold Quranic face (the KFGQPC
    /// font ships only regular and bold cuts). `.semibold` and heavier count as
    /// bold; everything lighter uses the regular face.
    fileprivate var isBoldish: Bool {
        switch self {
        case .semibold, .bold, .heavy, .black: true
        default: false
        }
    }

    /// The bundled Noto cut closest to this weight.
    fileprivate var notoCut: NotoCut {
        switch self {
        case .medium: .medium
        case .semibold: .semibold
        case .bold, .heavy, .black: .bold
        default: .regular
        }
    }
}
