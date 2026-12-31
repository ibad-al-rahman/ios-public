//
//  WidgetReminder.swift
//  PublicSectorWidgetBundle
//
//  Created by Hamza Jadid on 30/12/2026.
//

import Foundation
import MiqatKit

/// An event or recommended fast shown under "Events & reminders".
struct WidgetReminder: Equatable, Identifiable {
    enum Kind: Equatable, Hashable {
        case fast([FastingReason])
        case event(IslamicEvent)
    }

    let kind: Kind
    let hijriDay: Int
    let hijriMonthName: String?
    /// Days from the entry's date; 0 when it falls on that date.
    let daysAway: Int

    var id: Kind { kind }

    var hijriDayMonth: String {
        MiqatHijriDate.formattedDayMonth(day: hijriDay, monthName: hijriMonthName)
    }

    /// "Recommended fast", or "Isra and Mi'raj".
    var title: String {
        switch kind {
        case .fast: String(localized: "recommended_fast")
        case let .event(event): event.string
        }
    }

    /// The same wording as the app's daily screen: "Tomorrow it's 13 Rajab, one of the White
    /// Days, and also a Monday." for a fast, or "27 Rajab · in 15 days" for an event.
    var subtitle: String {
        switch kind {
        case let .fast(reasons): fastDescription(reasons: reasons)
        case .event: "\(hijriDayMonth) · \(relativeDay(.middleOfSentence))"
        }
    }

    /// Mirrors `FastingRecommendation.dayDescription` in the app.
    private func fastDescription(reasons: [FastingReason]) -> String {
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

    /// "today", "tomorrow", "in 15 days".
    private func relativeDay(_ context: Formatter.Context) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        formatter.formattingContext = context
        return formatter.localizedString(from: DateComponents(day: daysAway))
    }
}

extension FastingReason {
    /// The event the reason is named after, if any.
    var event: IslamicEvent? {
        switch self {
        case .ashura: .ashura
        case .dayOfArafah: .dayOfArafah
        default: nil
        }
    }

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

extension IslamicEvent {
    var string: String {
        switch self {
        case .ashura: String(localized: "ashura", table: "Events")
        case .battleOfBadr: String(localized: "battle_of_badr", table: "Events")
        case .islamicNewYear: String(localized: "islamic_new_year", table: "Events")
        case .mawlidAlNabi: String(localized: "mawlid_al_nabi", table: "Events")
        case .battleOfHattin: String(localized: "battle_of_hattin", table: "Events")
        case .battleOfMutah: String(localized: "battle_of_mutah", table: "Events")
        case .battleOfTabuk: String(localized: "battle_of_tabuk", table: "Events")
        case .israAndMiraj: String(localized: "isra_and_miraj", table: "Events")
        case .nisfShaban: String(localized: "nisf_shaban", table: "Events")
        case .firstOfRamadan: String(localized: "first_of_ramadan", table: "Events")
        case .conquestOfMecca: String(localized: "conquest_of_mecca", table: "Events")
        case .laylatAlQadr: String(localized: "laylat_al_qadr", table: "Events")
        case .eidAlFitr: String(localized: "eid_al_fitr", table: "Events")
        case .battleOfUhud: String(localized: "battle_of_uhud", table: "Events")
        case .dayOfArafah: String(localized: "day_of_arafah", table: "Events")
        case .eidAlAdha: String(localized: "eid_al_adha", table: "Events")
        }
    }
}
