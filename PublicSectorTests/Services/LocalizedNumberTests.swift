//
//  LocalizedNumberTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import Foundation
import MiqatKit
import Testing

@Suite
struct LocalizedNumberTests {
    @Test func followsTheLocaleNumberingSystemRegardlessOfLanguage() {
        #expect(1448.localizedNumber(locale: Locale(identifier: "en_US@numbers=arab")) == "١٤٤٨")
        #expect(1448.localizedNumber(locale: Locale(identifier: "ar@numbers=latn")) == "1448")
    }

    @Test func doesNotGroupDigits() {
        #expect(1448.localizedNumber(locale: Locale(identifier: "en_US")) == "1448")
    }

    @Test func zeroPadsToMinimumDigits() {
        #expect(5.localizedNumber(locale: Locale(identifier: "en_US"), minimumDigits: 2) == "05")
    }
}
