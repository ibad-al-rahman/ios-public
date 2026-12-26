//
//  DailyPrayerTimesFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import Foundation
import IbadAnalytics
import MiqatKit

@Reducer
struct DailyPrayerTimesFeature {
    @Dependency(\.miqatService) private var miqatService
    @Dependency(\.date) private var date
    @Dependency(\.continuousClock) private var clock

    /// How far ahead the next event is looked for.
    static let upcomingEventsWindowDays = 30
    /// How far ahead of today the next recommended fast is looked for.
    static let fastingLookaheadDays = 7

    @ObservableState
    struct State: Equatable {
        var date: Date = .now
        /// The current time, refreshed by the clock while the screen is up, so today's rows can
        /// show the current and next prayer.
        var now: Date = .now
        var hasAppeared: Bool = false
        var isDatePickerPresented: Bool = false
        var dayInfo: DayInfo = .init(
            id: "",
            fajr: .now,
            sunrise: .now,
            dhuhr: .now,
            asr: .now,
            maghrib: .now,
            ishaa: .now,
            hijri: "",
            hijriDay: 0,
            hijriMonth: 0,
            hijriYear: 0,
            hijriMonthName: nil,
            gregorian: .now,
            islamicEvents: []
        )
        /// The fajr of the day after `date`, where the selected day's ishaa ends.
        var nextFajr: Date = .now
        /// The selected day's events followed by the next event after it.
        var events: [DayEvent] = []
        /// For today, the next day it's recommended to fast; for any other date, that date if
        /// it's recommended.
        var fastingRecommendation: FastingRecommendation?
        /// Ramadan fasts the user still owes, mentioned alongside the recommendation.
        @SharedReader(.fastingLog) var fastingLog

        /// Describes the active calculation: the provider for precomputed times, or method · mazhab
        /// for astronomical ones.
        var calculationNote: String = ""

        var isToday: Bool {
            Calendar.current.isDate(date, inSameDayAs: now)
        }

        var canResetDate: Bool {
            isToday == false
        }

        var fastingMakeUpReminder: FastingRecommendation.MakeUpReminder? {
            fastingRecommendation?.makeUpReminder(missedCount: fastingLog.totalMissedCount)
        }

        var prayerRows: [PrayerRow] {
            let timings = dayInfo.timings
            guard isToday else {
                return timings.map { PrayerRow(prayer: $0.prayer, time: $0.time, status: .upcoming) }
            }

            let next = timings.first { $0.time > now }?.prayer
            return timings.map { prayer, time in
                let status: PrayerRow.Status
                if let end = dayInfo.periodEnd(of: prayer, nextFajr: nextFajr), time <= now, now < end {
                    status = .current(
                        until: end,
                        progress: now.timeIntervalSince(time) / end.timeIntervalSince(time)
                    )
                } else if prayer == next {
                    status = .next(remaining: time.timeIntervalSince(now))
                } else if time <= now {
                    status = .past
                } else {
                    status = .upcoming
                }
                return PrayerRow(prayer: prayer, time: time, status: status)
            }
        }

        var shareableText: String {
            """
            \(String(localized: "annual_prayer_times_title"))
            \(dayInfo.hijri)
            \(date.stringDate)

            🌌 \(String(localized: "fajr")): \(dayInfo.fajr.time) 🌌

            🌄 \(String(localized: "sunrise")): \(dayInfo.sunrise.time) 🌄

            ☀️ \(String(localized: "dhuhr")): \(dayInfo.dhuhr.time) ☀️

            🌆 \(String(localized: "asr")): \(dayInfo.asr.time) 🌆

            🌅 \(String(localized: "maghrib")): \(dayInfo.maghrib.time) 🌅

            🌃 \(String(localized: "ishaa")): \(dayInfo.ishaa.time) 🌃

            \(String(localized: "download_app"))
            \(String(localized: "android")): https://play.google.com/store/apps/details?id=org.ibadalrahman.publicsector
            \(String(localized: "ios")): https://apps.apple.com/lb/app/ibad-al-rahman/id6739705601
            """
        }
    }

    enum Action: BaseAction, BindableAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)
        case binding(BindingAction<State>)

        enum ViewAction {
            case onAppear
            case onDisappear
            case todayTapped
            case previousDayTapped
            case nextDayTapped
        }

        @CasePathable
        enum ReducerAction {
            case calculationMethodChanged
            case tick
        }

        @CasePathable
        enum DelegateAction { }

        @CasePathable
        enum DependentAction { }
    }

    var body: some ReducerOf<Self> {
        BindingReducer()
        AnalyticsReducer { state, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "DailyPrayerTimes")

            default:
                return .none
            }
        }
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                state.now = date.now
                if !state.hasAppeared {
                    state.hasAppeared = true
                    state.date = state.now
                }
                fillPrayerTimes(state: &state)
                return .merge(observeCalculationMethod(), startClock())

            case .view(.onDisappear):
                return .cancel(id: CancelID.clock)

            case .view(.todayTapped):
                state.now = date.now
                state.date = state.now
                fillPrayerTimes(state: &state)
                return .none

            case .view(.previousDayTapped):
                moveDate(byDays: -1, state: &state)
                return .none

            case .view(.nextDayTapped):
                moveDate(byDays: 1, state: &state)
                return .none

            case .reducer(.calculationMethodChanged):
                fillPrayerTimes(state: &state)
                return .none

            case .reducer(.tick):
                let wasToday = state.isToday
                state.now = date.now
                // Keep following today when the clock passes midnight.
                if wasToday, !state.isToday {
                    state.date = state.now
                    fillPrayerTimes(state: &state)
                }
                return .none

            case .binding(\.date):
                state.isDatePickerPresented = false
                fillPrayerTimes(state: &state)
                return .none

            default: return .none
            }
        }
    }

    private enum CancelID {
        case calculationMethodChanges
        case clock
    }

    /// Refreshes `now` every second so the next prayer's countdown shows live seconds.
    private func startClock() -> Effect<Action> {
        .run { send in
            for await _ in clock.timer(interval: .seconds(1)) {
                await send(.reducer(.tick))
            }
        }
        .cancellable(id: CancelID.clock, cancelInFlight: true)
    }

    private func moveDate(byDays days: Int, state: inout State) {
        guard let date = Calendar.current.date(byAdding: .day, value: days, to: state.date) else { return }
        state.date = date
        fillPrayerTimes(state: &state)
    }

    /// Recomputes when the method changes while the screen is up (e.g. the device location moved).
    private func observeCalculationMethod() -> Effect<Action> {
        .run { send in
            for await _ in miqatService.calculationMethodChanges() {
                await send(.reducer(.calculationMethodChanged))
            }
        }
        .cancellable(id: CancelID.calculationMethodChanges, cancelInFlight: true)
    }

    private func fillPrayerTimes(state: inout State) {
        state.dayInfo = DayInfo(from: miqatData(for: state.date))
        if let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: state.date) {
            state.nextFajr = miqatData(for: tomorrow).fajr
        }
        state.events = Self.dayEvents(
            on: state.date,
            from: miqatService.getUpcomingEvents(
                timestampSecs: localTimestamp(of: state.date),
                withinDays: Self.upcomingEventsWindowDays
            )
        )
        state.fastingRecommendation = if state.isToday {
            Self.nextRecommendedFast(
                after: state.date,
                in: miqatService.getFastingSchedule(
                    timestampSecs: localTimestamp(of: state.date),
                    withinDays: Self.fastingLookaheadDays
                )
            )
        } else {
            Self.recommendedFast(
                status: miqatService.getFastingStatus(timestampSecs: localTimestamp(of: state.date)),
                dayInfo: state.dayInfo
            )
        }
        state.calculationNote = calculationNote()
    }

    private func miqatData(for date: Date) -> MiqatData {
        miqatService.getMiqatData(timestampSecs: localTimestamp(of: date))
    }

    /// Miqat reads the UTC date of a timestamp, so shift by the local offset to land on the local day.
    private func localTimestamp(of date: Date) -> TimeInterval {
        date.timeIntervalSince1970 + TimeInterval(TimeZone.current.secondsFromGMT())
    }

    /// The events on `date`, followed by those on the first later date that has any.
    static func dayEvents(on date: Date, from occurrences: [MiqatEventOccurrence]) -> [DayEvent] {
        let events = occurrences.compactMap { occurrence -> DayEvent? in
            guard let days = daysAway(from: date, toUTCDay: occurrence.gregorianDate), days >= 0
            else { return nil }
            return DayEvent(
                event: occurrence.event,
                hijriDay: occurrence.hijriDate.day,
                hijriMonthName: occurrence.hijriDate.localeMonth,
                daysAway: days
            )
        }
        let nearestLater = events.map(\.daysAway).filter { $0 > 0 }.min()
        return events.filter { $0.daysAway == 0 || $0.daysAway == nearestLater }
    }

    /// The first day after `date` in `schedule` that it's recommended to fast.
    static func nextRecommendedFast(after date: Date, in schedule: [MiqatFastingDay]) -> FastingRecommendation? {
        for day in schedule {
            guard case let .recommended(reasons) = day.status,
                  let days = daysAway(from: date, toUTCDay: day.gregorianDate), days > 0
            else { continue }
            return FastingRecommendation(
                reasons: reasons,
                hijriDay: day.hijriDate.day,
                hijriMonthName: day.hijriDate.localeMonth,
                daysAway: days
            )
        }
        return nil
    }

    /// The selected day as a recommendation, when `status` says it's recommended to fast it.
    static func recommendedFast(status: FastingStatus, dayInfo: DayInfo) -> FastingRecommendation? {
        guard case let .recommended(reasons) = status else { return nil }
        return FastingRecommendation(
            reasons: reasons,
            hijriDay: dayInfo.hijriDay,
            hijriMonthName: dayInfo.hijriMonthName,
            daysAway: 0
        )
    }

    /// Calendar days from the local day of `date` to `utcDay`.
    ///
    /// Miqat reports days as midnight UTC of their Gregorian day, while `date` is local, so both are
    /// compared as calendar days rather than instants.
    private static func daysAway(from date: Date, toUTCDay utcDay: Date) -> Int? {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let selectedDay = local.dateComponents([.year, .month, .day], from: date)
        guard let selected = utc.date(from: selectedDay) else { return nil }
        return utc.dateComponents([.day], from: selected, to: utcDay).day
    }

    /// Builds the subtitle describing the active calculation method.
    private func calculationNote() -> String {
        switch miqatService.getCalculationMethod() {
        case .precomputed:
            return String(localized: "dar_el_fatwa_beirut")
        case let .astronomical(config):
            let methodName = switch config.method {
            case let .preset(method): method.string
            case .custom: String(localized: "method_custom")
            }
            return String(
                format: String(localized: "prayer_times_calculation_note"),
                methodName,
                config.mazhab.string
            )
        }
    }
}
