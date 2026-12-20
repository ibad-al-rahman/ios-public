//
//  QiblaFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import IbadAnalytics
import Testing
@testable import PublicSector

@MainActor
@Suite
struct QiblaFeatureTests {
    @Test
    func streamsAuthorizationLocationAndHeading() async {
        let (events, continuation) = AsyncStream.makeStream(of: CompassEvent.self)
        let store = TestStore(initialState: QiblaFeature.State()) {
            QiblaFeature()
        } withDependencies: {
            $0.analyticsClient = AnalyticsClient { _ in }
            $0.compass.events = { events }
            $0.miqatService.qiblaDirection = { latitude, longitude in
                #expect(latitude == 33.89)
                #expect(longitude == 35.50)
                return 137
            }
        }

        await store.send(.view(.onAppear))

        continuation.yield(.authorization(.authorized))
        await store.receive(\.reducer.compass) {
            $0.authorization = .authorized
        }

        continuation.yield(.location(latitude: 33.89, longitude: 35.50))
        await store.receive(\.reducer.compass) {
            $0.qiblaDirection = 137
        }

        continuation.yield(.heading(135))
        await store.receive(\.reducer.compass) {
            $0.heading = 135
        }
        #expect(store.state.isFacingQibla)

        await store.send(.view(.onDisappear))
    }

    @Test
    func requestsAuthorizationWhenNotDetermined() async {
        let requested = LockIsolated(false)
        let store = TestStore(initialState: QiblaFeature.State()) {
            QiblaFeature()
        } withDependencies: {
            $0.compass.requestAuthorization = { requested.setValue(true) }
        }

        await store.send(.reducer(.compass(.authorization(.notDetermined))))
        #expect(requested.value)
    }

    @Test
    func doesNotRequestAuthorizationWhenDenied() async {
        let store = TestStore(initialState: QiblaFeature.State()) {
            QiblaFeature()
        }

        await store.send(.reducer(.compass(.authorization(.denied)))) {
            $0.authorization = .denied
        }
    }

    @Test
    func headingUnwrapsAcrossNorth() async {
        let store = TestStore(initialState: QiblaFeature.State(heading: 350)) {
            QiblaFeature()
        }

        await store.send(.reducer(.compass(.heading(10)))) {
            $0.heading = 370
        }
        await store.send(.reducer(.compass(.heading(340)))) {
            $0.heading = 340
        }
    }

    @Test
    func isFacingQiblaWithinToleranceAcrossNorth() {
        #expect(QiblaFeature.State(qiblaDirection: 2, heading: 718).isFacingQibla)
        #expect(QiblaFeature.State(qiblaDirection: 137, heading: 142).isFacingQibla)
        #expect(!QiblaFeature.State(qiblaDirection: 137, heading: 143).isFacingQibla)
        #expect(!QiblaFeature.State(qiblaDirection: 137, heading: nil).isFacingQibla)
    }

    @Test
    func turnDirectionTakesTheShortestWay() {
        #expect(QiblaFeature.State(qiblaDirection: 137, heading: 95).turnDirection == .right(degrees: 42))
        #expect(QiblaFeature.State(qiblaDirection: 137, heading: 180).turnDirection == .left(degrees: 43))
        // Across north: from 350° the Qibla at 10° is 20° to the right, not 340° to the left.
        #expect(QiblaFeature.State(qiblaDirection: 10, heading: 350).turnDirection == .right(degrees: 20))
        #expect(QiblaFeature.State(qiblaDirection: 350, heading: 730).turnDirection == .left(degrees: 20))
    }

    @Test
    func turnDirectionIsNilWhenFacingOrUnknown() {
        #expect(QiblaFeature.State(qiblaDirection: 137, heading: 140).turnDirection == nil)
        #expect(QiblaFeature.State(qiblaDirection: 137, heading: nil).turnDirection == nil)
        #expect(QiblaFeature.State(qiblaDirection: nil, heading: 90).turnDirection == nil)
    }
}
