//
//  TabBarCustomizationFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import IbadAnalytics
import IbadRemoteConfig
import SwiftUI

@Reducer
struct TabBarCustomizationFeature {
    @Dependency(\.remoteConfig) private var remoteConfig
    @Dependency(\.dismiss) private var dismiss

    @ObservableState
    struct State: Equatable {
        @Shared(.pinnedTabs) var pinnedTabs
        /// Tabs whose feature flag is on. Pinned tabs outside this list stay pinned but hidden,
        /// so they come back if the flag is turned on again.
        var availableTabs: [PinnableTab] = PinnableTab.allCases

        var visiblePinnedTabs: [PinnableTab] {
            pinnedTabs.filter(availableTabs.contains)
        }

        var unpinnedTabs: [PinnableTab] {
            availableTabs.filter { !pinnedTabs.contains($0) }
        }

        var canPin: Bool {
            pinnedTabs.count < PinnableTab.maxPinned
        }
    }

    enum Action: BaseAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)

        enum ViewAction {
            case onAppear
            case onPin(PinnableTab)
            case onUnpin(PinnableTab)
            /// Offsets are positions in `visiblePinnedTabs`.
            case onMove(IndexSet, Int)
            case onTapDone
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
                return .screen(name: "TabBarCustomization")

            default:
                return .none
            }
        }
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                state.availableTabs = PinnableTab.allCases.filter { tab in
                    tab.featureFlag.map { remoteConfig.isFlagEnabled(key: $0) } ?? true
                }
                return .none

            case let .view(.onPin(tab)):
                guard state.canPin, !state.pinnedTabs.contains(tab) else { return .none }
                state.$pinnedTabs.withLock { $0.append(tab) }
                return .none

            case let .view(.onUnpin(tab)):
                state.$pinnedTabs.withLock { $0.removeAll { $0 == tab } }
                return .none

            case let .view(.onMove(offsets, destination)):
                var visible = state.visiblePinnedTabs
                visible.move(fromOffsets: offsets, toOffset: destination)
                let hidden = state.pinnedTabs.filter { !visible.contains($0) }
                state.$pinnedTabs.withLock { $0 = visible + hidden }
                return .none

            case .view(.onTapDone):
                return .run { _ in await dismiss() }

            default:
                return .none
            }
        }
    }
}
