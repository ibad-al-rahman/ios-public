//
//  ToolsFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Testing
@testable import PublicSector

@MainActor
@Suite
struct ToolsFeatureTests {
    @Test
    func listsTabsNotPinnedToTabBar() {
        @Shared(.pinnedTabs) var pinnedTabs
        $pinnedTabs.withLock { $0 = [.qibla, .adhkar] }

        #expect(ToolsFeature.State().unpinnedTabs == [.settings, .events, .fastingLog])
    }

    @Test
    func tapEventsOpensEvents() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTap(.events))) {
            $0.destination = .events(EventsFeature.State())
        }
    }

    @Test
    func tapQiblaOpensQibla() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTap(.qibla))) {
            $0.destination = .qibla(QiblaFeature.State())
        }
    }

    @Test
    func tapFastingLogOpensFastingLog() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTap(.fastingLog))) {
            $0.destination = .fastingLog(FastingLogFeature.State())
        }
    }

    @Test
    func tapAdhkarOpensAdhkar() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTap(.adhkar))) {
            $0.destination = .adhkar(AdhkarFeature.State())
        }
    }

    @Test
    func tapSettingsOpensSettings() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTap(.settings))) {
            $0.destination = .settings(SettingsFeature.State())
        }
    }

    @Test
    func tapEditOpensTabBarCustomization() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTapEdit)) {
            $0.destination = .tabBarCustomization(TabBarCustomizationFeature.State())
        }
    }
}
