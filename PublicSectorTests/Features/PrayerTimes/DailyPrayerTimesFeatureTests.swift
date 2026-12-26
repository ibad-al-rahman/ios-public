//
//  DailyPrayerTimesFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 21/12/2026.
//

import ComposableArchitecture
import Foundation
import IbadAnalytics
import MiqatKit
import Testing
@testable import PublicSector

@MainActor
@Suite
struct DailyPrayerTimesFeatureTests {
    /// Local midnight of 21 December 2026, whatever time zone the tests run in.
    private static let day = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_797_854_400))

    private static func time(_ hour: Int, _ minute: Int, dayOffset: Int = 0) -> Date {
        day.addingTimeInterval(TimeInterval(dayOffset * 86_400 + hour * 3_600 + minute * 60))
    }

    private static func dayInfo(imsak: Date? = nil, eid: Date? = nil) -> DayInfo {
        DayInfo(
            id: "20261221",
            imsak: imsak,
            fajr: time(5, 0),
            sunrise: time(6, 38),
            eid: eid,
            dhuhr: time(11, 35),
            asr: time(14, 14),
            maghrib: time(16, 37),
            ishaa: time(17, 59),
            hijri: "12 Rajab 1448",
            hijriDay: 12,
            hijriMonth: 7,
            hijriYear: 1448,
            hijriMonthName: "Rajab",
            gregorian: day,
            islamicEvents: []
        )
    }

    private static func state(
        now: Date,
        date: Date? = nil,
        dayInfo: DayInfo = dayInfo()
    ) -> DailyPrayerTimesFeature.State {
        var state = DailyPrayerTimesFeature.State()
        state.now = now
        state.date = date ?? now
        state.dayInfo = dayInfo
        state.nextFajr = time(5, 1, dayOffset: 1)
        return state
    }

    // MARK: - Prayer rows

    @Test
    func rowsArePlainWhenViewingAnotherDay() {
        let state = Self.state(now: Self.time(15, 0), date: Self.time(12, 0, dayOffset: 1))

        #expect(state.prayerRows.map(\.status) == Array(repeating: PrayerRow.Status.upcoming, count: 6))
    }

    @Test
    func currentPrayerRunsUntilTheNextOneAndTheFollowingIsNext() {
        let state = Self.state(now: Self.time(15, 0))

        #expect(state.prayerRows.map(\.prayer) == [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .ishaa])
        #expect(state.prayerRows.map(\.status) == [
            .past,
            .past,
            .past,
            .current(until: Self.time(16, 37), progress: 46.0 / 143.0),
            .next(remaining: 97 * 60),
            .upcoming,
        ])
    }

    @Test
    func fajrIsCurrentUntilSunrise() {
        let state = Self.state(now: Self.time(5, 30))

        #expect(state.prayerRows.map(\.status) == [
            .current(until: Self.time(6, 38), progress: 30.0 / 98.0),
            .next(remaining: 68 * 60),
            .upcoming,
            .upcoming,
            .upcoming,
            .upcoming,
        ])
    }

    @Test
    func nothingIsCurrentBetweenSunriseAndDhuhr() {
        let state = Self.state(now: Self.time(9, 0))

        #expect(state.prayerRows.map(\.status) == [
            .past,
            .past,
            .next(remaining: 155 * 60),
            .upcoming,
            .upcoming,
            .upcoming,
        ])
    }

    @Test
    func eidIsCurrentUntilDhuhr() {
        let state = Self.state(now: Self.time(8, 0), dayInfo: Self.dayInfo(eid: Self.time(7, 23)))

        #expect(state.prayerRows.map(\.prayer) == [.fajr, .sunrise, .eid, .dhuhr, .asr, .maghrib, .ishaa])
        #expect(state.prayerRows.map(\.status) == [
            .past,
            .past,
            .current(until: Self.time(11, 35), progress: 37.0 / 252.0),
            .next(remaining: 215 * 60),
            .upcoming,
            .upcoming,
            .upcoming,
        ])
    }

    @Test
    func imsakIsNextBeforeDawnInRamadan() {
        let state = Self.state(now: Self.time(4, 0), dayInfo: Self.dayInfo(imsak: Self.time(4, 40)))

        #expect(state.prayerRows.map(\.prayer) == [.imsak, .fajr, .sunrise, .dhuhr, .asr, .maghrib, .ishaa])
        #expect(state.prayerRows.map(\.status) == [
            .next(remaining: 40 * 60),
            .upcoming,
            .upcoming,
            .upcoming,
            .upcoming,
            .upcoming,
            .upcoming,
        ])
    }

    @Test
    func ishaaIsCurrentUntilTomorrowsFajrWithNothingNext() {
        let state = Self.state(now: Self.time(20, 0))

        #expect(state.prayerRows.map(\.status) == [
            .past,
            .past,
            .past,
            .past,
            .past,
            .current(until: Self.time(5, 1, dayOffset: 1), progress: 121.0 / 662.0),
        ])
    }

    // MARK: - Upcoming events

    private static func occurrence(
        _ event: IslamicEvent,
        year: Int,
        month: Int,
        day: Int
    ) throws -> MiqatEventOccurrence {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let date = try #require(utc.date(from: DateComponents(year: year, month: month, day: day)))
        return MiqatEventOccurrence(
            event: event,
            gregorianDate: date,
            hijriDate: MiqatHijriDate(day: 1, month: 1, year: 1448)
        )
    }

    @Test
    func dayEventsKeepsTheSelectedDayAndTheNearestLaterDate() throws {
        let occurrences = try [
            Self.occurrence(.ashura, year: 2026, month: 12, day: 21),
            Self.occurrence(.israAndMiraj, year: 2027, month: 1, day: 5),
            Self.occurrence(.nisfShaban, year: 2027, month: 1, day: 15),
        ]

        let events = DailyPrayerTimesFeature.dayEvents(on: Self.time(12, 0), from: occurrences)

        #expect(events.map(\.event) == [.ashura, .israAndMiraj])
        #expect(events.map(\.daysAway) == [0, 15])
    }

    @Test
    func dayEventsIncludesEveryEventOnTheNearestLaterDate() throws {
        let occurrences = try [
            Self.occurrence(.battleOfBadr, year: 2026, month: 12, day: 31),
            Self.occurrence(.conquestOfMecca, year: 2026, month: 12, day: 31),
        ]

        let events = DailyPrayerTimesFeature.dayEvents(on: Self.time(12, 0), from: occurrences)

        #expect(events.map(\.event) == [.battleOfBadr, .conquestOfMecca])
        #expect(events.map(\.daysAway) == [10, 10])
    }

    @Test
    func dayEventsIsEmptyWithoutOccurrences() {
        #expect(DailyPrayerTimesFeature.dayEvents(on: Self.time(12, 0), from: []).isEmpty)
    }

    @Test
    func eventsAreLookedUpThirtyDaysAheadOfTheLocalDay() async throws {
        let now = Self.time(15, 0)
        let next = try Self.occurrence(.israAndMiraj, year: 2027, month: 1, day: 6)
        let store = makeStore(state: Self.state(now: now), now: now)
        let expectedTimestamp = Self.time(15, 0, dayOffset: 1).timeIntervalSince1970
            + TimeInterval(TimeZone.current.secondsFromGMT())
        store.dependencies.miqatService.getUpcomingEvents = { timestampSecs, withinDays in
            #expect(timestampSecs == expectedTimestamp)
            #expect(withinDays == 30)
            return [next]
        }

        await store.send(.view(.nextDayTapped)) {
            $0.date = Self.time(15, 0, dayOffset: 1)
            $0.events = [DayEvent(
                event: .israAndMiraj,
                hijriDay: 1,
                hijriMonthName: next.hijriDate.localeMonth,
                daysAway: 14
            )]
        }
    }

    // MARK: - Fasting

    private static func fastingDay(
        _ status: FastingStatus,
        dayOffset: Int,
        hijriDay: Int = 12
    ) throws -> MiqatFastingDay {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let date = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 21 + dayOffset)))
        return MiqatFastingDay(
            gregorianDate: date,
            hijriDate: MiqatHijriDate(day: hijriDay, month: 7, year: 1448),
            status: status
        )
    }

    @Test
    func nextRecommendedFastSkipsTodayAndDaysThatArentRecommended() throws {
        let schedule = try [
            Self.fastingDay(.recommended(reasons: [.monday]), dayOffset: 0),
            Self.fastingDay(.obligatory, dayOffset: 1),
            Self.fastingDay(.forbidden(reason: .dayOfTashreeq), dayOffset: 2),
            Self.fastingDay(.recommended(reasons: [.whiteDay, .monday]), dayOffset: 3, hijriDay: 13),
            Self.fastingDay(.recommended(reasons: [.whiteDay]), dayOffset: 4, hijriDay: 14),
        ]

        let recommendation = DailyPrayerTimesFeature.nextRecommendedFast(after: Self.time(12, 0), in: schedule)

        #expect(recommendation?.reasons == [.whiteDay, .monday])
        #expect(recommendation?.hijriDay == 13)
        #expect(recommendation?.daysAway == 3)
    }

    @Test
    func nextRecommendedFastIsNilWithoutARecommendedDay() throws {
        let schedule = try [
            Self.fastingDay(.obligatory, dayOffset: 1),
            Self.fastingDay(.obligatory, dayOffset: 2),
        ]

        #expect(DailyPrayerTimesFeature.nextRecommendedFast(after: Self.time(12, 0), in: schedule) == nil)
    }

    @Test
    func recommendedFastDescribesTheSelectedDay() {
        let dayInfo = Self.dayInfo()

        let recommendation = DailyPrayerTimesFeature.recommendedFast(
            status: .recommended(reasons: [.thursday]),
            dayInfo: dayInfo
        )

        #expect(recommendation == FastingRecommendation(
            reasons: [.thursday],
            hijriDay: 12,
            hijriMonthName: "Rajab",
            daysAway: 0
        ))
        #expect(DailyPrayerTimesFeature.recommendedFast(status: .permissible, dayInfo: dayInfo) == nil)
        #expect(DailyPrayerTimesFeature.recommendedFast(status: .obligatory, dayInfo: dayInfo) == nil)
        #expect(DailyPrayerTimesFeature.recommendedFast(
            status: .forbidden(reason: .eidAlFitr),
            dayInfo: dayInfo
        ) == nil)
    }

    @Test
    func todayLooksAheadAWeekForTheNextRecommendedFast() async throws {
        let now = Self.time(15, 0)
        let whiteDay = try Self.fastingDay(.recommended(reasons: [.whiteDay]), dayOffset: 1, hijriDay: 13)
        let store = makeStore(state: Self.state(now: now, date: Self.time(9, 0, dayOffset: 3)), now: now)
        let expectedTimestamp = now.timeIntervalSince1970 + TimeInterval(TimeZone.current.secondsFromGMT())
        store.dependencies.miqatService.getFastingSchedule = { timestampSecs, withinDays in
            #expect(timestampSecs == expectedTimestamp)
            #expect(withinDays == 7)
            return [whiteDay]
        }

        await store.send(.view(.todayTapped)) {
            $0.date = now
            $0.fastingRecommendation = FastingRecommendation(
                reasons: [.whiteDay],
                hijriDay: 13,
                hijriMonthName: whiteDay.hijriDate.localeMonth,
                daysAway: 1
            )
        }
    }

    @Test
    func anotherDayShowsItsOwnFastingStatus() async {
        let now = Self.time(15, 0)
        let store = makeStore(state: Self.state(now: now), now: now)
        let expectedTimestamp = Self.time(15, 0, dayOffset: 1).timeIntervalSince1970
            + TimeInterval(TimeZone.current.secondsFromGMT())
        store.dependencies.miqatService.getFastingStatus = { timestampSecs in
            #expect(timestampSecs == expectedTimestamp)
            return .recommended(reasons: [.thursday])
        }

        await store.send(.view(.nextDayTapped)) {
            $0.date = Self.time(15, 0, dayOffset: 1)
        }
        #expect(store.state.fastingRecommendation?.reasons == [.thursday])
        #expect(store.state.fastingRecommendation?.hijriDay == store.state.dayInfo.hijriDay)
        #expect(store.state.fastingRecommendation?.daysAway == 0)
    }

    private static func recommendation(_ reasons: [FastingReason], daysAway: Int = 3) -> FastingRecommendation {
        FastingRecommendation(reasons: reasons, hijriDay: 13, hijriMonthName: "Rajab", daysAway: daysAway)
    }

    @Test
    func makeUpReminderIsNilWithNothingOwed() {
        #expect(Self.recommendation([.monday]).makeUpReminder(missedCount: 0) == nil)
    }

    @Test
    func makeUpReminderAvoidsASecondAlsoAfterSeveralReasons() {
        #expect(Self.recommendation([.monday]).makeUpReminder(missedCount: 3) == .also(missedCount: 3))
        #expect(Self.recommendation([.whiteDay, .monday]).makeUpReminder(missedCount: 3) == .and(missedCount: 3))
    }

    @Test
    func makeUpReminderMentionsRamadanIsNearInShaban() {
        #expect(Self.recommendation([.shaban]).makeUpReminder(missedCount: 1) == .ramadanIsNear(missedCount: 1))
        #expect(
            Self.recommendation([.shaban, .monday]).makeUpReminder(missedCount: 2) == .ramadanIsNear(missedCount: 2)
        )
    }

    @Test
    func makeUpReminderCountsMissedFastsOfEveryYear() {
        var state = Self.state(now: Self.time(15, 0))
        state.fastingRecommendation = Self.recommendation([.monday])
        @Shared(.fastingLog) var log
        $log.withLock {
            $0.toggleMissed(day: 3, inYear: 1446)
            $0.toggleMissed(day: 10, inYear: 1447)
            $0.toggleMissed(day: 11, inYear: 1447)
        }

        #expect(state.fastingMakeUpReminder == .also(missedCount: 3))

        state.fastingRecommendation = nil
        #expect(state.fastingMakeUpReminder == nil)
    }

    @Test(.enabled(if: Bundle.main.preferredLocalizations.first == "en"))
    func dayDescriptionReadsAsASentence() {
        #expect(
            Self.recommendation([.whiteDay, .monday]).dayDescription
                == "In 3 days it's 13 Rajab, one of the White Days, and also a Monday."
        )
        #expect(Self.recommendation([.thursday], daysAway: 1).dayDescription == "Tomorrow it's 13 Rajab, a Thursday.")
        #expect(Self.recommendation([.whiteDay], daysAway: 0).dayDescription == "It's 13 Rajab, one of the White Days.")
        #expect(
            FastingRecommendation.MakeUpReminder.also(missedCount: 1).string
                == "You also have 1 missed fast to make up."
        )
        #expect(
            FastingRecommendation.MakeUpReminder.and(missedCount: 3).string
                == "And you have 3 missed fasts to make up."
        )
    }

    // MARK: - Date navigation

    private func makeStore(
        state: DailyPrayerTimesFeature.State,
        now: Date
    ) -> TestStoreOf<DailyPrayerTimesFeature> {
        let store = TestStore(initialState: state) {
            DailyPrayerTimesFeature()
        } withDependencies: {
            $0.analyticsClient = AnalyticsClient { _ in }
            $0.date.now = now
            $0.miqatService.getMiqatData = { MiqatService.liveValue.previewMiqatData($0, .default) }
            $0.miqatService.getCalculationMethod = { .default }
            $0.miqatService.getUpcomingEvents = { _, _ in [] }
            $0.miqatService.getFastingStatus = { _ in .permissible }
            $0.miqatService.getFastingSchedule = { _, _ in [] }
        }
        store.exhaustivity = .off
        return store
    }

    @Test
    func chevronsMoveOneDay() async {
        let now = Self.time(15, 0)
        let store = makeStore(state: Self.state(now: now), now: now)

        await store.send(.view(.nextDayTapped)) {
            $0.date = Self.time(15, 0, dayOffset: 1)
        }
        await store.send(.view(.previousDayTapped)) {
            $0.date = now
        }
        await store.send(.view(.previousDayTapped)) {
            $0.date = Self.time(15, 0, dayOffset: -1)
        }
    }

    @Test
    func todayReturnsToTheCurrentDate() async {
        let now = Self.time(15, 0)
        let store = makeStore(state: Self.state(now: now, date: Self.time(9, 0, dayOffset: 40)), now: now)

        await store.send(.view(.todayTapped)) {
            $0.date = now
        }
    }

    @Test
    func pickingADateClosesThePicker() async {
        let now = Self.time(15, 0)
        var state = Self.state(now: now)
        state.isDatePickerPresented = true
        let store = makeStore(state: state, now: now)
        let picked = Self.time(0, 0, dayOffset: 10)

        await store.send(.binding(.set(\.date, picked))) {
            $0.date = picked
            $0.isDatePickerPresented = false
        }
    }

    // MARK: - Clock

    @Test
    func tickFollowsTodayPastMidnight() async {
        let lateNight = Self.time(23, 59)
        let afterMidnight = Self.time(0, 0, dayOffset: 1).addingTimeInterval(5)
        let store = makeStore(state: Self.state(now: lateNight), now: afterMidnight)

        await store.send(.reducer(.tick)) {
            $0.now = afterMidnight
            $0.date = afterMidnight
        }
    }

    @Test
    func tickKeepsAnotherSelectedDay() async {
        let lateNight = Self.time(23, 59)
        let afterMidnight = Self.time(0, 0, dayOffset: 1).addingTimeInterval(5)
        let selected = Self.time(12, 0, dayOffset: 5)
        let store = makeStore(state: Self.state(now: lateNight, date: selected), now: afterMidnight)

        await store.send(.reducer(.tick)) {
            $0.now = afterMidnight
            $0.date = selected
        }
    }
}
