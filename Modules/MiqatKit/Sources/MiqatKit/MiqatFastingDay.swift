//
//  MiqatFastingDay.swift
//  MiqatKit
//
//  Created by Hamza Jadid on 21/12/2026.
//

import Foundation
import Miqat

/// A day in a fasting schedule and the ruling on fasting it.
public struct MiqatFastingDay: Sendable, Equatable {
    /// Midnight UTC of the day.
    public let gregorianDate: Date
    public let hijriDate: MiqatHijriDate
    public let status: FastingStatus

    public init(gregorianDate: Date, hijriDate: MiqatHijriDate, status: FastingStatus) {
        self.gregorianDate = gregorianDate
        self.hijriDate = hijriDate
        self.status = status
    }

    init(from fastingDay: FastingDay) {
        self.gregorianDate = Date(timeIntervalSince1970: TimeInterval(fastingDay.gregorianTimestampSecs))
        self.hijriDate = MiqatHijriDate(from: fastingDay.hijriDate)
        self.status = fastingDay.status
    }
}
