//
//  MiqatHijriDate+Formatted.swift
//  MiqatKit
//
//  Created by Hamza Jadid on 14/03/2026.
//

import Foundation

extension MiqatHijriDate {
    /// The day in the system's number system (e.g. "١٢" when Arabic numerals are configured).
    public var localizedDay: String {
        day.localizedNumber()
    }

    /// The year in the system's number system, without grouping (e.g. "1448" or "١٤٤٨").
    public var localizedYear: String {
        year.localizedNumber()
    }

    /// "12 Rajab 1448", or `nil` when the month name can't be resolved.
    public var formatted: String? {
        localeMonth.map { "\(localizedDay) \($0) \(localizedYear)" }
    }

    /// "12 Rajab", or just the day when `monthName` is `nil`, with the day in the system's number system.
    public static func formattedDayMonth(day: Int, monthName: String?) -> String {
        let localizedDay = day.localizedNumber()
        return if let monthName {
            "\(localizedDay) \(monthName)"
        } else {
            localizedDay
        }
    }
}
