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
    let reasons: [FastingReason]
    let hijriDay: Int
    let hijriMonthName: String?
    /// Days from the selected date; 0 when describing the selected date itself.
    let daysAway: Int

    var hijriDayMonth: String {
        MiqatHijriDate.formattedDayMonth(day: hijriDay, monthName: hijriMonthName)
    }
}

extension FastingReason {
    var string: String {
        switch self {
        case .monday: String(localized: "fasting_reason_monday")
        case .thursday: String(localized: "fasting_reason_thursday")
        case .whiteDay: String(localized: "fasting_reason_white_day")
        case .tasua: String(localized: "fasting_reason_tasua")
        case .ashura: String(localized: "fasting_reason_ashura")
        case .shaban: String(localized: "fasting_reason_shaban")
        case .sixOfShawwal: String(localized: "fasting_reason_six_of_shawwal")
        case .dayOfArafah: String(localized: "fasting_reason_day_of_arafah")
        }
    }
}
