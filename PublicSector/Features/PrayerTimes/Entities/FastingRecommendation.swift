//
//  FastingRecommendation.swift
//  PublicSector
//
//  Created by Hamza Jadid on 21/12/2026.
//

import Foundation
import MiqatKit

/// A day it's recommended to fast: the selected day, or the next one after today.
struct FastingRecommendation: Equatable {
    /// How the reminder of owed Ramadan fasts follows the day's description.
    enum MakeUpReminder: Equatable {
        /// "You also have 3 missed fasts to make up."
        case also(missedCount: Int)
        /// "And you have 3 missed fasts to make up.", avoiding a second "also" after a day with
        /// several reasons.
        case and(missedCount: Int)
        /// "Ramadan is near, and you still have 3 missed fasts to make up."
        case ramadanIsNear(missedCount: Int)
    }

    let reasons: [FastingReason]
    let hijriDay: Int
    let hijriMonthName: String?
    /// Days from the selected date; 0 when describing the selected date itself.
    let daysAway: Int

    var hijriDayMonth: String {
        MiqatHijriDate.formattedDayMonth(day: hijriDay, monthName: hijriMonthName)
    }

    /// "In 3 days it's 13 Rajab, one of the White Days, and also a Monday.", or
    /// "It's 13 Rajab, …" when describing the selected date itself.
    var dayDescription: String {
        let phrases = reasons.map(\.phrase)
        let reasonList = if let last = phrases.last, phrases.count > 1 {
            String(localized: "fasting_reasons_and_also \(ListFormatter.localizedString(byJoining: Array(phrases.dropLast()))) \(last)")
        } else {
            phrases.first ?? ""
        }

        guard daysAway > 0 else {
            return String(localized: "fasting_day_is \(hijriDayMonth) \(reasonList)")
        }
        let when = String(localized: "fasting_days_away \(daysAway)")
        return String(localized: "fasting_day_is_relative \(when) \(hijriDayMonth) \(reasonList)")
    }

    /// The reminder to follow `dayDescription` with, or `nil` when no fasts are owed.
    ///
    /// It only states what's owed: whether a make-up fast may be combined with a recommended
    /// one, or must come before it, differs between scholars.
    func makeUpReminder(missedCount: Int) -> MakeUpReminder? {
        guard missedCount > 0 else { return nil }
        if reasons.contains(.shaban) {
            return .ramadanIsNear(missedCount: missedCount)
        }
        return reasons.count > 1 ? .and(missedCount: missedCount) : .also(missedCount: missedCount)
    }
}

extension FastingRecommendation.MakeUpReminder {
    var string: String {
        switch self {
        case let .also(count): String(localized: "fasting_make_up_also \(count)")
        case let .and(count): String(localized: "fasting_make_up_and \(count)")
        case let .ramadanIsNear(count): String(localized: "fasting_make_up_ramadan_is_near \(count)")
        }
    }
}

extension FastingReason {
    /// The reason as it reads after the date, e.g. "13 Rajab, *one of the White Days*".
    var phrase: String {
        switch self {
        case .monday: String(localized: "fasting_reason_monday_phrase")
        case .thursday: String(localized: "fasting_reason_thursday_phrase")
        case .whiteDay: String(localized: "fasting_reason_white_day_phrase")
        case .tasua: String(localized: "fasting_reason_tasua_phrase")
        case .ashura: String(localized: "fasting_reason_ashura_phrase")
        case .shaban: String(localized: "fasting_reason_shaban_phrase")
        case .sixOfShawwal: String(localized: "fasting_reason_six_of_shawwal_phrase")
        case .dayOfArafah: String(localized: "fasting_reason_day_of_arafah_phrase")
        }
    }
}
