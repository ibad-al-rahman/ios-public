//
//  AppFeatureCurrentLocationTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import MiqatKit
import Testing
@testable import PublicSector

@MainActor
@Suite
struct AppFeatureCurrentLocationTests {
    private nonisolated static let istanbul = Miqat.Coordinates(latitude: 41.01, longitude: 28.97, elevation: 0)
    private nonisolated static let astronomical = MiqatPrayerTimesCalculationMethod.astronomical(
        AstronomicalConfig(coordinates: Miqat.Coordinates(latitude: 33.89, longitude: 35.50, elevation: 0), method: .preset(.muslimWorldLeague))
    )

    @Test
    func becomingActiveRelocatesAndRefreshesDependents() async {
        @Shared(.useCurrentLocation) var useCurrentLocation
        $useCurrentLocation.withLock { $0 = true }

        let relocatedTo = LockIsolated<Miqat.Coordinates?>(nil)
        let notificationsScheduled = LockIsolated(false)
        let widgetsReloaded = LockIsolated(false)
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.currentLocation.currentCoordinates = { Self.istanbul }
            $0.miqatService.getCalculationMethod = { Self.astronomical }
            $0.miqatService.relocate = { relocatedTo.setValue($0); return true }
            $0.prayerTimesNotificationScheduler.scheduleNotifications = { notificationsScheduled.setValue(true) }
            $0.widgetReloader.reloadAll = { widgetsReloaded.setValue(true) }
        }

        await store.send(.view(.sceneDidBecomeActive))
        await store.finish()

        #expect(relocatedTo.value == Self.istanbul)
        #expect(notificationsScheduled.value)
        #expect(widgetsReloaded.value)
    }

    @Test
    func becomingActiveWithoutMeaningfulMoveLeavesDependentsAlone() async {
        @Shared(.useCurrentLocation) var useCurrentLocation
        $useCurrentLocation.withLock { $0 = true }

        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.currentLocation.currentCoordinates = { Self.istanbul }
            $0.miqatService.getCalculationMethod = { Self.astronomical }
            $0.miqatService.relocate = { _ in false }
        }

        // Unimplemented scheduler/reloader endpoints fail the test if they are called.
        await store.send(.view(.sceneDidBecomeActive))
        await store.finish()
    }

    @Test
    func becomingActiveWhenNotFollowingLocationDoesNotLocate() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        // `currentLocation.currentCoordinates` is unimplemented, so calling it fails the test.
        await store.send(.view(.sceneDidBecomeActive))
        await store.finish()
    }
}
