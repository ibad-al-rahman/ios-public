import Testing
import UIKit
@testable import IbadDesign

@Suite struct FontRegistrationTests {
    @Test func registersQuranicFacesFromBundle() {
        // Registration is idempotent; calling twice must not fail.
        IbadDesign.registerFonts()
        IbadDesign.registerFonts()

        #expect(UIFont(name: IbadDesign.FontName.quranicRegular, size: 12) != nil)
        #expect(UIFont(name: IbadDesign.FontName.quranicBold, size: 12) != nil)
    }

    @Test(arguments: [
        IbadDesign.FontName.textRegular,
        IbadDesign.FontName.textMedium,
        IbadDesign.FontName.textSemibold,
        IbadDesign.FontName.textBold,
        IbadDesign.FontName.arabicRegular,
        IbadDesign.FontName.arabicMedium,
        IbadDesign.FontName.arabicSemibold,
        IbadDesign.FontName.arabicBold,
    ])
    func registersNotoFacesFromBundle(name: String) {
        IbadDesign.registerFonts()

        #expect(UIFont(name: name, size: 12) != nil)
    }
}
