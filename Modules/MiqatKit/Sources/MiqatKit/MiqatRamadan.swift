//
//  MiqatRamadan.swift
//  MiqatKit
//
//  Created by Hamza Jadid on 20/12/2026.
//

import Foundation
import Miqat

/// A Ramadan month: its Hijri year, its length, and today's position in it.
public struct MiqatRamadan: Sendable, Equatable {
    public let hijriYear: Int
    /// 29 or 30.
    public let dayCount: Int
    /// Today's day of this Ramadan, or `nil` once it has ended.
    public let currentDay: Int?

    public init(hijriYear: Int, dayCount: Int, currentDay: Int?) {
        self.hijriYear = hijriYear
        self.dayCount = dayCount
        self.currentDay = currentDay
    }

    private static let ramadanMonth: UInt8 = 9

    /// The Ramadan in progress at `timestampSecs`, or the most recent one before it.
    static func latest(asOf timestampSecs: TimeInterval) -> MiqatRamadan {
        let today = HijriDateInfo.fromTimestamp(timestampSecs: Int64(timestampSecs)).date()
        let hijriYear = Int(today.year) - (today.month < ramadanMonth ? 1 : 0)
        return MiqatRamadan(
            hijriYear: hijriYear,
            dayCount: dayCount(hijriYear: hijriYear, near: timestampSecs),
            currentDay: today.month == ramadanMonth ? Int(today.day) : nil
        )
    }

    /// Days from the first of Ramadan to Eid al-Fitr. Ramadan falls within a year of
    /// `timestampSecs`, so the Gregorian years either side of it are enough to find both.
    private static func dayCount(hijriYear: Int, near timestampSecs: TimeInterval) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let gregorianYear = calendar.component(.year, from: Date(timeIntervalSince1970: timestampSecs))

        let occurrences = (gregorianYear - 1...gregorianYear + 1)
            .flatMap { Miqat.eventsForGregorianYear(gregorianYear: Int32($0)) }
            .filter { $0.hijriDate.year == hijriYear }

        guard let start = occurrences.first(where: { $0.event == .firstOfRamadan }),
              let eid = occurrences.first(where: { $0.event == .eidAlFitr })
        else { return 30 }

        let secondsPerDay = 86_400.0
        return Int((Double(eid.gregorianTimestampSecs - start.gregorianTimestampSecs) / secondsPerDay).rounded())
    }
}
