//
//  PrayerRow.swift
//  PublicSector
//
//  Created by Hamza Jadid on 21/12/2026.
//

import Foundation

/// One line of the daily timings card, with where it stands relative to now.
struct PrayerRow: Equatable, Identifiable {
    enum Status: Equatable {
        /// Not reached yet, or the selected date isn't today.
        case upcoming
        /// Its time has passed today.
        case past
        /// The prayer whose time is in, until `until`. `progress` runs from 0 to 1 over that period.
        case current(until: Date, progress: Double)
        /// The first time still ahead today.
        case next(remaining: TimeInterval)
    }

    let prayer: Prayer
    let time: Date
    let status: Status

    var id: Prayer { prayer }
}

extension DayInfo {
    /// The day's times in display order. Imsak (Ramadan) and Eid appear only on the days they apply.
    var timings: [(prayer: Prayer, time: Date)] {
        var timings: [(prayer: Prayer, time: Date)] = []
        if let imsak { timings.append((.imsak, imsak)) }
        timings.append((.fajr, fajr))
        timings.append((.sunrise, sunrise))
        if let eid { timings.append((.eid, eid)) }
        timings.append((.dhuhr, dhuhr))
        timings.append((.asr, asr))
        timings.append((.maghrib, maghrib))
        timings.append((.ishaa, ishaa))
        return timings
    }

    /// When the time of `prayer` ends, or `nil` for rows that mark a moment rather than a prayer
    /// (imsak, sunrise). Fajr ends at sunrise, Eid at dhuhr, and ishaa at the next day's fajr.
    func periodEnd(of prayer: Prayer, nextFajr: Date) -> Date? {
        switch prayer {
        case .imsak, .sunrise: nil
        case .fajr: sunrise
        case .eid: dhuhr
        case .dhuhr: asr
        case .asr: maghrib
        case .maghrib: ishaa
        case .ishaa: nextFajr
        }
    }
}
