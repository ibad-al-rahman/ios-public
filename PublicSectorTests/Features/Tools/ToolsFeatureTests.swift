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
    func tapEventsOpensEvents() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTapEvents)) {
            $0.destination = .events(EventsFeature.State())
        }
    }

    @Test
    func tapQiblaOpensQibla() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTapQibla)) {
            $0.destination = .qibla(QiblaFeature.State())
        }
    }

    @Test
    func tapFastingLogOpensFastingLog() async {
        let store = TestStore(initialState: ToolsFeature.State()) {
            ToolsFeature()
        }

        await store.send(.view(.onTapFastingLog)) {
            $0.destination = .fastingLog(FastingLogFeature.State())
        }
    }
}
