//
//  DayEvent.swift
//  PublicSector
//
//  Created by Hamza Jadid on 21/12/2026.
//

import Foundation
import MiqatKit

/// An Islamic event shown on the daily screen: one on the selected day, or the next one after it.
struct DayEvent: Equatable, Identifiable {
    let event: IslamicEvent
    let hijriDay: Int
    let hijriMonthName: String?
    /// Days from the selected date to the event; 0 when it falls on the selected date.
    let daysAway: Int

    var id: IslamicEvent { event }

    var hijriDayMonth: String {
        MiqatHijriDate.formattedDayMonth(day: hijriDay, monthName: hijriMonthName)
    }
}
