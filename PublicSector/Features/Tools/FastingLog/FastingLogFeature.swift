//
//  FastingLogFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Foundation
import IbadAnalytics
import MiqatKit

@Reducer
struct FastingLogFeature {
    @Dependency(\.date.now) private var now
    @Dependency(\.miqatService) private var miqatService

    @ObservableState
    struct State: Equatable {
        enum DayStatus: Equatable {
            case fasted
            case missed
            case upcoming
        }

        /// The Ramadan shown in the grid; `nil` until the screen appears.
        var ramadan: MiqatRamadan?
        @Shared(.fastingLog) var log: FastingLog

        init(ramadan: MiqatRamadan? = nil) {
            self.ramadan = ramadan
        }

        /// Days of the shown Ramadan that have started, today included.
        var elapsedCount: Int {
            guard let ramadan else { return 0 }
            return ramadan.currentDay ?? ramadan.dayCount
        }

        var missedCount: Int {
            guard let ramadan else { return 0 }
            return log.missedDays(inYear: ramadan.hijriYear).count
        }

        var fastedCount: Int { elapsedCount - missedCount }

        var upcomingCount: Int { (ramadan?.dayCount ?? 0) - elapsedCount }

        func status(ofDay day: Int) -> DayStatus {
            guard let ramadan, day <= elapsedCount else { return .upcoming }
            return log.missedDays(inYear: ramadan.hijriYear).contains(day) ? .missed : .fasted
        }
    }

    enum Action: BaseAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)

        enum ViewAction {
            case onAppear
            case onTapDay(Int)
        }

        @CasePathable
        enum ReducerAction { }

        @CasePathable
        enum DelegateAction { }

        @CasePathable
        enum DependentAction { }
    }

    var body: some ReducerOf<Self> {
        AnalyticsReducer { _, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "FastingLog")

            default:
                return .none
            }
        }
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                state.ramadan = miqatService.getLatestRamadan(now.timeIntervalSince1970)
                return .none

            case let .view(.onTapDay(day)):
                guard let ramadan = state.ramadan, state.status(ofDay: day) != .upcoming
                else { return .none }
                state.$log.withLock { $0.toggleMissed(day: day, inYear: ramadan.hijriYear) }
                return .none

            default:
                return .none
            }
        }
    }
}
