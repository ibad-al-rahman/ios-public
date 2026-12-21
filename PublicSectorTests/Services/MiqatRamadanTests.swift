//
//  MiqatRamadanTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import Foundation
import MiqatKit
import Testing

/// Runs the live `MiqatService` against the real Miqat calendar.
@Suite
struct MiqatRamadanTests {
    private let service = MiqatService.liveValue

    private func timestamp(_ year: Int, _ month: Int, _ day: Int) -> TimeInterval {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
        return date?.timeIntervalSince1970 ?? 0
    }

    @Test
    func duringRamadanReturnsTodaysDay() {
        // 5 March 2026 falls mid Ramadan 1447.
        let ramadan = service.getLatestRamadan(timestamp(2026, 3, 5))

        #expect(ramadan.hijriYear == 1447)
        #expect((10...20).contains(ramadan.currentDay ?? 0))
        #expect([29, 30].contains(ramadan.dayCount))
    }

    @Test
    func afterRamadanReturnsTheRamadanJustEnded() {
        // 20 December 2026 is in Rajab 1448, so the latest Ramadan is 1447's.
        let ramadan = service.getLatestRamadan(timestamp(2026, 12, 20))

        #expect(ramadan.hijriYear == 1447)
        #expect(ramadan.currentDay == nil)
        #expect([29, 30].contains(ramadan.dayCount))
    }

    @Test
    func afterEidReturnsThatYearsRamadan() {
        // 1 May 2026 is in Dhu al-Qadah 1447.
        let ramadan = service.getLatestRamadan(timestamp(2026, 5, 1))

        #expect(ramadan.hijriYear == 1447)
        #expect(ramadan.currentDay == nil)
    }
}
