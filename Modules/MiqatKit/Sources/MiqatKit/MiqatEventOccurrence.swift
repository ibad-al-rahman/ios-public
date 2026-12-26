//
//  MiqatEventOccurance.swift
//  MiqatKit
//
//  Created by Hamza Jadid on 14/03/2026.
//

import Foundation
import Miqat

public struct MiqatEventOccurrence: Sendable, Equatable {
    public let event: IslamicEvent
    public let gregorianDate: Date
    public let hijriDate: MiqatHijriDate

    public init(event: IslamicEvent, gregorianDate: Date, hijriDate: MiqatHijriDate) {
        self.event = event
        self.gregorianDate = gregorianDate
        self.hijriDate = hijriDate
    }

    init(from islamicEventOccurrence: IslamicEventOccurrence) {
        self.event = islamicEventOccurrence.event
        self.hijriDate = MiqatHijriDate(from: islamicEventOccurrence.hijriDate)
        self.gregorianDate = Date(timeIntervalSince1970: TimeInterval(islamicEventOccurrence.gregorianTimestampSecs))
    }
}

extension MiqatEventOccurrence: Identifiable {
    /// An event happens once per Hijri year, but a Gregorian year can hold two of the same event
    /// (2030 starts two Ramadans), so the event alone doesn't identify an occurrence.
    public struct ID: Hashable, Sendable {
        public let event: IslamicEvent
        public let hijriYear: Int
    }

    public var id: ID { ID(event: event, hijriYear: hijriDate.year) }
}
