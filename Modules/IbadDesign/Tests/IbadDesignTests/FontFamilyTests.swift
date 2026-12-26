import SwiftUI
import Testing
@testable import IbadDesign

@Suite struct FontFamilyTests {
    typealias Name = IbadDesign.FontName

    @Test func textUsesNotoSansInANonArabicInterface() {
        #expect(FontFamily.text.faceName(for: .light, arabicInterface: false) == Name.textRegular)
        #expect(FontFamily.text.faceName(for: .regular, arabicInterface: false) == Name.textRegular)
        #expect(FontFamily.text.faceName(for: .medium, arabicInterface: false) == Name.textMedium)
        #expect(FontFamily.text.faceName(for: .semibold, arabicInterface: false) == Name.textSemibold)
        #expect(FontFamily.text.faceName(for: .bold, arabicInterface: false) == Name.textBold)
        #expect(FontFamily.text.faceName(for: .black, arabicInterface: false) == Name.textBold)
    }

    @Test func textUsesNotoNaskhArabicInAnArabicInterface() {
        #expect(FontFamily.text.faceName(for: .regular, arabicInterface: true) == Name.arabicRegular)
        #expect(FontFamily.text.faceName(for: .medium, arabicInterface: true) == Name.arabicMedium)
        #expect(FontFamily.text.faceName(for: .semibold, arabicInterface: true) == Name.arabicSemibold)
        #expect(FontFamily.text.faceName(for: .bold, arabicInterface: true) == Name.arabicBold)
    }

    @Test(arguments: [false, true])
    func arabicUsesNotoNaskhArabicWhateverTheInterface(arabicInterface: Bool) {
        #expect(FontFamily.arabic.faceName(for: .regular, arabicInterface: arabicInterface) == Name.arabicRegular)
        #expect(FontFamily.arabic.faceName(for: .bold, arabicInterface: arabicInterface) == Name.arabicBold)
    }

    @Test func quranicFoldsSemiboldAndHeavierOntoBold() {
        #expect(FontFamily.quranic.faceName(for: .medium, arabicInterface: false) == Name.quranicRegular)
        #expect(FontFamily.quranic.faceName(for: .semibold, arabicInterface: false) == Name.quranicBold)
    }

    @Test func systemHasNoRegisteredFace() {
        #expect(FontFamily.system.faceName(for: .regular, arabicInterface: false) == nil)
    }

    @Test func headlineDefaultsToSemibold() {
        #expect(TypeScale.headline.defaultWeight == .semibold)
        #expect(TypeScale.body.defaultWeight == .regular)
    }
}
