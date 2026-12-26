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
        @SharedReader(.pinnedTabs) var pinnedTabs
        @Presents var destination: Destination.State?

        /// Screens that aren't in the tab bar, so they're reached from here instead.
        var unpinnedTabs: [PinnableTab] {
            PinnableTab.allCases.filter { !pinnedTabs.contains($0) }
        }
    }

    enum Action: BaseAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)

        enum ViewAction {
            case onAppear
            case onTap(PinnableTab)
            case onTapEdit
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
            case let .view(.onTap(tab)):
                state.destination = Destination.State(tab)
                return .none

            case .view(.onTapEdit):
                state.destination = .tabBarCustomization(TabBarCustomizationFeature.State())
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
            case adhkar(AdhkarFeature.State)
            case settings(SettingsFeature.State)
            case events(EventsFeature.State)
            case qibla(QiblaFeature.State)
            case fastingLog(FastingLogFeature.State)
            case tabBarCustomization(TabBarCustomizationFeature.State)

            init(_ tab: PinnableTab) {
                switch tab {
                case .adhkar: self = .adhkar(AdhkarFeature.State())
                case .settings: self = .settings(SettingsFeature.State())
                case .events: self = .events(EventsFeature.State())
                case .qibla: self = .qibla(QiblaFeature.State())
                case .fastingLog: self = .fastingLog(FastingLogFeature.State())
                }
            }
        }

        enum Action {
            case adhkar(AdhkarFeature.Action)
            case settings(SettingsFeature.Action)
            case events(EventsFeature.Action)
            case qibla(QiblaFeature.Action)
            case fastingLog(FastingLogFeature.Action)
            case tabBarCustomization(TabBarCustomizationFeature.Action)
        }

        var body: some ReducerOf<Self> {
            Scope(state: \.adhkar, action: \.adhkar) {
                AdhkarFeature()
            }
            Scope(state: \.settings, action: \.settings) {
                SettingsFeature()
            }
            Scope(state: \.events, action: \.events) {
                EventsFeature()
            }
            Scope(state: \.qibla, action: \.qibla) {
                QiblaFeature()
            }
            Scope(state: \.fastingLog, action: \.fastingLog) {
                FastingLogFeature()
            }
            Scope(state: \.tabBarCustomization, action: \.tabBarCustomization) {
                TabBarCustomizationFeature()
            }
        }
    }
}
