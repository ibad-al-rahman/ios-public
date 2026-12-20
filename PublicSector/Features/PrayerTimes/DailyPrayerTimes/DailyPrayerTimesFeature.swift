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

    @ObservableState
    struct State: Equatable {
        var date: Date = .now
        var hasAppeared: Bool = false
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

        /// A note describing the active non-default calculation method (method · mazhab),
        /// or `nil` when the default precomputed provider is used and nothing should be shown.
        var calculationNote: String?

        var canResetDate: Bool {
            Calendar.current.isDateInToday(date) == false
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
        }

        @CasePathable
        enum ReducerAction {
            case calculationMethodChanged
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
                if !state.hasAppeared {
                    state.hasAppeared = true
                    state.date = .now
                }
                fillPrayerTimes(state: &state)
                return observeCalculationMethod()

            case .reducer(.calculationMethodChanged):
                fillPrayerTimes(state: &state)
                return .none

            case .binding(\.date):
                fillPrayerTimes(state: &state)
                return .none

            default: return .none
            }
        }
    }

    private enum CancelID {
        case calculationMethodChanges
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
        let tzOffset = TimeZone.current.secondsFromGMT()
        let timestamp = state.date.timeIntervalSince1970 + TimeInterval(tzOffset)
        let miqatData = miqatService.getMiqatData(timestampSecs: timestamp)
        state.dayInfo = DayInfo(from: miqatData)
        state.calculationNote = calculationNote()
    }

    /// Builds the footer note for the active method. Only astronomical methods produce a note;
    /// the default precomputed provider (Dar El Fatwa Beirut) returns `nil`.
    private func calculationNote() -> String? {
        switch miqatService.getCalculationMethod() {
        case .precomputed:
            return nil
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
