//
//  FastingLogFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Foundation
import IbadAnalytics
import MiqatKit
import Testing
@testable import PublicSector

@MainActor
@Suite
struct FastingLogFeatureTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let midRamadan = MiqatRamadan(hijriYear: 1448, dayCount: 30, currentDay: 14)
    private static let pastRamadan = MiqatRamadan(hijriYear: 1447, dayCount: 29, currentDay: nil)

    private func makeStore(
        ramadan: MiqatRamadan = midRamadan,
        log: FastingLog = FastingLog()
    ) -> TestStoreOf<FastingLogFeature> {
        @Shared(.fastingLog) var shared
        $shared.withLock { $0 = log }
        return TestStore(initialState: FastingLogFeature.State(ramadan: ramadan)) {
            FastingLogFeature()
        } withDependencies: {
            $0.analyticsClient = AnalyticsClient { _ in }
        }
    }

    @Test
    func onAppearResolvesLatestRamadanAsOfNow() async {
        let store = TestStore(initialState: FastingLogFeature.State()) {
            FastingLogFeature()
        } withDependencies: {
            $0.analyticsClient = AnalyticsClient { _ in }
            $0.date.now = Self.now
            $0.miqatService.getLatestRamadan = { timestampSecs in
                #expect(timestampSecs == Self.now.timeIntervalSince1970)
                return Self.midRamadan
            }
        }

        await store.send(.view(.onAppear)) {
            $0.ramadan = Self.midRamadan
        }
    }

    @Test
    func elapsedDaysDefaultToFasted() {
        let state = FastingLogFeature.State(ramadan: Self.midRamadan)

        #expect(state.status(ofDay: 1) == .fasted)
        #expect(state.status(ofDay: 14) == .fasted)
        #expect(state.status(ofDay: 15) == .upcoming)
        #expect(state.fastedCount == 14)
        #expect(state.missedCount == 0)
        #expect(state.upcomingCount == 16)
    }

    @Test
    func everyDayHasElapsedOnceRamadanIsOver() {
        let state = FastingLogFeature.State(ramadan: Self.pastRamadan)

        #expect(state.status(ofDay: 29) == .fasted)
        #expect(state.fastedCount == 29)
        #expect(state.upcomingCount == 0)
    }

    @Test
    func tappingAnElapsedDayTogglesMissed() async {
        let store = makeStore()

        await store.send(.view(.onTapDay(5))) {
            $0.$log.withLock { $0.missedDays = [1448: [5]] }
        }
        #expect(store.state.status(ofDay: 5) == .missed)
        #expect(store.state.fastedCount == 13)
        #expect(store.state.missedCount == 1)

        await store.send(.view(.onTapDay(5))) {
            $0.$log.withLock { $0.missedDays = [:] }
        }
        #expect(store.state.status(ofDay: 5) == .fasted)
    }

    @Test
    func tappingAnUpcomingDayDoesNothing() async {
        let store = makeStore()

        await store.send(.view(.onTapDay(15)))
    }

    @Test
    func missedDaysAreKeptPerRamadan() async {
        let store = makeStore(log: FastingLog(missedDays: [1447: [3, 4]]))

        #expect(store.state.missedCount == 0)

        await store.send(.view(.onTapDay(1))) {
            $0.$log.withLock { $0.missedDays = [1447: [3, 4], 1448: [1]] }
        }
        #expect(store.state.missedCount == 1)
        #expect(store.state.log.totalMissedCount == 3)
    }
}
