//
//  WidgetFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/03/2025.
//

import ComposableArchitecture
import Foundation
import MiqatKit

@Reducer
struct WidgetFeature {
    /// How far ahead the next event is looked for, matching the app's daily screen.
    static let upcomingEventsWindowDays = 30
    /// How far ahead the next recommended fast is looked for, matching the app's daily screen.
    static let fastingLookaheadDays = 7

    @ObservableState
    struct State: Equatable {
        let date: Date
        let prayerTimes: DayPrayerTimes
        let currentPrayer: Prayer
        let upcomingPrayer: Prayer
        let upcomingPrayerDate: Date
        /// Today's events, then the next recommended fast, then the next later event.
        let reminders: [WidgetReminder]

        /// Whether the upcoming prayer falls after the entry's day, i.e. tomorrow's fajr.
        var isUpcomingPrayerTomorrow: Bool {
            !Calendar.current.isDate(upcomingPrayerDate, inSameDayAs: date)
        }

        init(date: Date) {
            self.date = date
            @Dependency(\.miqatService) var miqatService
            let tzOffset = TimeZone.current.secondsFromGMT()
            let timestamp = date.timeIntervalSince1970 + TimeInterval(tzOffset)

            let data = miqatService.getMiqatData(timestampSecs: timestamp)
            let prayerTimes = DayPrayerTimes(from: data)
            self.prayerTimes = prayerTimes

            let tomorrowDate = Calendar.current.startOfDay(for: date.addingTimeInterval(86400))
            let tomorrowTimestamp = tomorrowDate.timeIntervalSince1970 + TimeInterval(tzOffset)
            let tomorrowData = miqatService.getMiqatData(timestampSecs: tomorrowTimestamp)
            let tomorrowPrayerTimes = DayPrayerTimes(from: tomorrowData)

            if date < prayerTimes.fajr {
                self.currentPrayer = .ishaa
                self.upcomingPrayer = .fajr
                self.upcomingPrayerDate = prayerTimes.fajr
            } else if date < prayerTimes.sunrise {
                self.currentPrayer = .fajr
                self.upcomingPrayer = .sunrise
                self.upcomingPrayerDate = prayerTimes.sunrise
            } else if date < prayerTimes.dhuhr {
                self.currentPrayer = .sunrise
                self.upcomingPrayer = .dhuhr
                self.upcomingPrayerDate = prayerTimes.dhuhr
            } else if date < prayerTimes.asr {
                self.currentPrayer = .dhuhr
                self.upcomingPrayer = .asr
                self.upcomingPrayerDate = prayerTimes.asr
            } else if date < prayerTimes.maghrib {
                self.currentPrayer = .asr
                self.upcomingPrayer = .maghrib
                self.upcomingPrayerDate = prayerTimes.maghrib
            } else if date < prayerTimes.ishaa {
                self.currentPrayer = .maghrib
                self.upcomingPrayer = .ishaa
                self.upcomingPrayerDate = prayerTimes.ishaa
            } else {
                self.currentPrayer = .ishaa
                self.upcomingPrayer = .fajr
                self.upcomingPrayerDate = tomorrowPrayerTimes.fajr
            }

            self.reminders = Self.reminders(
                on: date,
                events: miqatService.getUpcomingEvents(
                    timestampSecs: timestamp,
                    withinDays: WidgetFeature.upcomingEventsWindowDays
                ),
                fastingSchedule: miqatService.getFastingSchedule(
                    timestampSecs: timestamp,
                    withinDays: WidgetFeature.fastingLookaheadDays
                )
            )
        }

        /// Today's events, then the first day after today it's recommended to fast, then the
        /// events on the first later day that has any.
        ///
        /// An event that is also the fast's reason on the same day (Ashura, the Day of Arafah) is
        /// left out, since the fast already names it.
        static func reminders(
            on date: Date,
            events: [MiqatEventOccurrence],
            fastingSchedule: [MiqatFastingDay]
        ) -> [WidgetReminder] {
            let fast = fastingSchedule.lazy.compactMap { day -> WidgetReminder? in
                guard case let .recommended(reasons) = day.status, !reasons.isEmpty,
                      let days = daysAway(from: date, toUTCDay: day.gregorianDate), days > 0
                else { return nil }
                return WidgetReminder(
                    kind: .fast(reasons),
                    hijriDay: day.hijriDate.day,
                    hijriMonthName: day.hijriDate.localeMonth,
                    daysAway: days
                )
            }.first

            let dayEvents = events.compactMap { occurrence -> WidgetReminder? in
                guard let days = daysAway(from: date, toUTCDay: occurrence.gregorianDate), days >= 0
                else { return nil }
                if let fast, case let .fast(reasons) = fast.kind, fast.daysAway == days,
                   reasons.contains(where: { $0.event == occurrence.event }) {
                    return nil
                }
                return WidgetReminder(
                    kind: .event(occurrence.event),
                    hijriDay: occurrence.hijriDate.day,
                    hijriMonthName: occurrence.hijriDate.localeMonth,
                    daysAway: days
                )
            }
            let nearestLater = dayEvents.map(\.daysAway).filter { $0 > 0 }.min()

            return dayEvents.filter { $0.daysAway == 0 }
                + [fast].compactMap { $0 }
                + dayEvents.filter { $0.daysAway > 0 && $0.daysAway == nearestLater }
        }

        /// Calendar days from the local day of `date` to `utcDay`.
        ///
        /// Miqat reports days as midnight UTC of their Gregorian day, while `date` is local, so both
        /// are compared as calendar days rather than instants.
        private static func daysAway(from date: Date, toUTCDay utcDay: Date) -> Int? {
            var local = Calendar(identifier: .gregorian)
            local.timeZone = .current
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = .gmt
            let selectedDay = local.dateComponents([.year, .month, .day], from: date)
            guard let selected = utc.date(from: selectedDay) else { return nil }
            return utc.dateComponents([.day], from: selected, to: utcDay).day
        }
    }

    enum Action { }

    var body: some ReducerOf<Self> {
        EmptyReducer()
    }
}
