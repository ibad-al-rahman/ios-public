//
//  ToolsFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import IbadAnalytics

@Reducer
struct ToolsFeature {
    @ObservableState
    struct State: Equatable {
        @Presents var destination: Destination.State?
    }

    enum Action: BaseAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)

        enum ViewAction {
            case onAppear
            case onTapEvents
            case onTapQibla
            case onTapFastingLog
        }

        @CasePathable
        enum ReducerAction { }

        @CasePathable
        enum DelegateAction { }

        @CasePathable
        enum DependentAction {
            case destination(PresentationAction<Destination.Action>)
        }
    }

    var body: some ReducerOf<Self> {
        AnalyticsReducer { _, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "Tools")

            default:
                return .none
            }
        }
        Reduce { state, action in
            switch action {
            case .view(.onTapEvents):
                state.destination = .events(EventsFeature.State())
                return .none

            case .view(.onTapQibla):
                state.destination = .qibla(QiblaFeature.State())
                return .none

            case .view(.onTapFastingLog):
                state.destination = .fastingLog(FastingLogFeature.State())
                return .none

            default:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.dependent.destination) {
            Destination()
        }
    }
}

extension ToolsFeature {
    @Reducer
    struct Destination {
        enum State: Equatable {
            case events(EventsFeature.State)
            case qibla(QiblaFeature.State)
            case fastingLog(FastingLogFeature.State)
        }

        enum Action {
            case events(EventsFeature.Action)
            case qibla(QiblaFeature.Action)
            case fastingLog(FastingLogFeature.Action)
        }

        var body: some ReducerOf<Self> {
            Scope(state: \.events, action: \.events) {
                EventsFeature()
            }
            Scope(state: \.qibla, action: \.qibla) {
                QiblaFeature()
            }
            Scope(state: \.fastingLog, action: \.fastingLog) {
                FastingLogFeature()
            }
        }
    }
}
