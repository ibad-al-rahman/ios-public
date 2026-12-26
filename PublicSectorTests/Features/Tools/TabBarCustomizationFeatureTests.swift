//
//  TabBarCustomizationFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import IbadAnalytics
import Testing
@testable import PublicSector

@MainActor
@Suite
struct TabBarCustomizationFeatureTests {
    @Test
    func appearHidesFeatureFlaggedOffTabs() async {
        let store = TestStore(initialState: TabBarCustomizationFeature.State()) {
            TabBarCustomizationFeature()
        } withDependencies: {
            $0.analyticsClient = AnalyticsClient { _ in }
            $0.remoteConfig.isFlagEnabled = { $0 != .qiblaScreen }
        }

        await store.send(.view(.onAppear)) {
            $0.availableTabs = [.adhkar, .settings, .events, .fastingLog]
        }
    }

    @Test
    func pinAppendsToTabBar() async {
        let store = TestStore(initialState: TabBarCustomizationFeature.State()) {
            TabBarCustomizationFeature()
        }

        await store.send(.view(.onPin(.qibla))) {
            $0.$pinnedTabs.withLock { $0 = [.adhkar, .settings, .qibla] }
        }
    }

    @Test
    func pinIgnoredWhenTabBarIsFull() async {
        @Shared(.pinnedTabs) var pinnedTabs
        $pinnedTabs.withLock { $0 = [.adhkar, .settings, .events] }
        let store = TestStore(initialState: TabBarCustomizationFeature.State()) {
            TabBarCustomizationFeature()
        }

        #expect(!store.state.canPin)
        await store.send(.view(.onPin(.qibla)))
    }

    @Test
    func unpinMovesTabToTools() async {
        let store = TestStore(initialState: TabBarCustomizationFeature.State()) {
            TabBarCustomizationFeature()
        }

        await store.send(.view(.onUnpin(.adhkar))) {
            $0.$pinnedTabs.withLock { $0 = [.settings] }
        }
        #expect(store.state.unpinnedTabs == [.adhkar, .events, .qibla, .fastingLog])
    }

    @Test
    func moveReordersTabBar() async {
        @Shared(.pinnedTabs) var pinnedTabs
        $pinnedTabs.withLock { $0 = [.adhkar, .settings, .events] }
        let store = TestStore(initialState: TabBarCustomizationFeature.State()) {
            TabBarCustomizationFeature()
        }

        await store.send(.view(.onMove(IndexSet(integer: 2), 0))) {
            $0.$pinnedTabs.withLock { $0 = [.events, .adhkar, .settings] }
        }
    }

    @Test
    func moveKeepsHiddenPinnedTabs() async {
        @Shared(.pinnedTabs) var pinnedTabs
        $pinnedTabs.withLock { $0 = [.adhkar, .qibla, .settings] }
        let store = TestStore(
            initialState: TabBarCustomizationFeature.State(availableTabs: [.adhkar, .settings, .events])
        ) {
            TabBarCustomizationFeature()
        }

        #expect(store.state.visiblePinnedTabs == [.adhkar, .settings])
        await store.send(.view(.onMove(IndexSet(integer: 1), 0))) {
            $0.$pinnedTabs.withLock { $0 = [.settings, .adhkar, .qibla] }
        }
    }
}
