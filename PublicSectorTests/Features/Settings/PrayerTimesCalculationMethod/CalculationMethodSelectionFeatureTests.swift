//
//  CalculationMethodSelectionFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Foundation
import MiqatKit
import Testing
@testable import PublicSector

@MainActor
@Suite
struct CalculationMethodSelectionFeatureTests {
    private nonisolated static let now = Date(timeIntervalSince1970: 1_766_200_000)
    private nonisolated static let istanbul = Miqat.Coordinates(latitude: 41.01, longitude: 28.97, elevation: 0)
    private nonisolated static let beirut = Miqat.Coordinates(latitude: 33.89, longitude: 35.50, elevation: 0)

    @Test
    func enablingCurrentLocationFollowsDeviceLocation() async {
        let savedMethod = LockIsolated<MiqatPrayerTimesCalculationMethod?>(nil)
        let widgetsReloaded = LockIsolated(false)
        let store = TestStore(initialState: CalculationMethodSelectionFeature.State()) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            Self.baseDependencies(&$0)
            $0.currentLocation.requestAuthorization = { .authorized }
            $0.currentLocation.currentCoordinates = { Self.istanbul }
            $0.currentLocation.placeName = { _ in "Istanbul" }
            $0.miqatService.setCalculationMethod = { savedMethod.setValue($0) }
            $0.widgetReloader.reloadAll = { widgetsReloaded.setValue(true) }
        }

        let expectedMethod = MiqatPrayerTimesCalculationMethod.astronomical(
            AstronomicalConfig(coordinates: Self.istanbul, method: .preset(.muslimWorldLeague))
        )

        await store.send(.view(.useCurrentLocationToggled(true))) {
            $0.isLocating = true
        }
        await store.receive(\.reducer.currentLocationResponse.success) {
            $0.isLocating = false
            $0.$useCurrentLocation.withLock { $0 = true }
            $0.currentCoordinates = Self.istanbul
            $0.preview = Self.preview(expectedMethod)
        }
        await store.receive(\.reducer.placeNameResolved) {
            $0.currentLocationName = "Istanbul"
        }

        #expect(savedMethod.value == expectedMethod)
        #expect(widgetsReloaded.value)
    }

    @Test
    func enablingCurrentLocationWhenDeniedShowsAlertAndStaysOff() async {
        let store = TestStore(initialState: CalculationMethodSelectionFeature.State()) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            $0.currentLocation.requestAuthorization = { .denied }
        }

        await store.send(.view(.useCurrentLocationToggled(true))) {
            $0.isLocating = true
        }
        await store.receive(\.reducer.locationAccessDenied) {
            $0.isLocating = false
            $0.destination = .alert(.locationAccessDenied)
        }
        #expect(!store.state.useCurrentLocation)
    }

    @Test
    func enablingCurrentLocationWithoutFixShowsAlertAndStaysOff() async {
        let store = TestStore(initialState: CalculationMethodSelectionFeature.State()) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            $0.currentLocation.requestAuthorization = { .authorized }
            $0.currentLocation.currentCoordinates = { throw CurrentLocationError.timedOut }
        }

        await store.send(.view(.useCurrentLocationToggled(true))) {
            $0.isLocating = true
        }
        await store.receive(\.reducer.currentLocationResponse.failure) {
            $0.isLocating = false
            $0.destination = .alert(.currentLocationUnavailable)
        }
        #expect(!store.state.useCurrentLocation)
    }

    @Test
    func disablingCurrentLocationRestoresManualLocation() async {
        let savedMethod = LockIsolated<MiqatPrayerTimesCalculationMethod?>(nil)
        let beirut = Settings.SelectedLocation(name: "Beirut", latitude: Self.beirut.latitude, longitude: Self.beirut.longitude)
        Self.followCurrentLocation(manualLocation: beirut)
        let store = TestStore(initialState: Self.state(coordinates: Self.istanbul)) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            Self.baseDependencies(&$0)
            $0.miqatService.setCalculationMethod = { savedMethod.setValue($0) }
        }

        let expectedMethod = MiqatPrayerTimesCalculationMethod.astronomical(
            AstronomicalConfig(coordinates: Self.beirut, method: .preset(.muslimWorldLeague))
        )

        await store.send(.view(.useCurrentLocationToggled(false))) {
            $0.$useCurrentLocation.withLock { $0 = false }
            $0.preview = Self.preview(expectedMethod)
        }

        #expect(savedMethod.value == expectedMethod)
    }

    @Test
    func disablingCurrentLocationWithoutManualLocationKeepsLastFix() async {
        let savedMethod = LockIsolated<MiqatPrayerTimesCalculationMethod?>(nil)
        Self.followCurrentLocation(manualLocation: nil)
        let store = TestStore(initialState: Self.state(coordinates: Self.istanbul)) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            Self.baseDependencies(&$0)
            $0.miqatService.setCalculationMethod = { savedMethod.setValue($0) }
        }

        let expectedMethod = MiqatPrayerTimesCalculationMethod.astronomical(
            AstronomicalConfig(coordinates: Self.istanbul, method: .preset(.muslimWorldLeague))
        )

        await store.send(.view(.useCurrentLocationToggled(false))) {
            $0.$useCurrentLocation.withLock { $0 = false }
            $0.$selectedLocation.withLock {
                $0 = Settings.SelectedLocation(
                    name: "Istanbul",
                    latitude: Self.istanbul.latitude,
                    longitude: Self.istanbul.longitude
                )
            }
            $0.preview = Self.preview(expectedMethod)
        }

        #expect(savedMethod.value == expectedMethod)
    }

    @Test
    func appearingWhileFollowingCurrentLocationShowsItsName() async {
        let config = AstronomicalConfig(coordinates: Self.istanbul, method: .preset(.egyptian))
        Self.followCurrentLocation(manualLocation: nil)
        let store = TestStore(initialState: Self.state(coordinates: nil)) {
            CalculationMethodSelectionFeature()
        } withDependencies: {
            Self.baseDependencies(&$0)
            $0.miqatService.getRetainedAstronomicalConfig = { config }
            $0.currentLocation.placeName = { _ in "Istanbul" }
        }

        await store.send(.view(.onAppear)) {
            $0.astronomicalMethod = .preset(.egyptian)
            $0.currentCoordinates = Self.istanbul
            $0.preview = Self.preview(.astronomical(config))
        }
        await store.receive(\.reducer.placeNameResolved) {
            $0.currentLocationName = "Istanbul"
        }
    }

    // MARK: - Helpers

    private static func baseDependencies(_ dependencies: inout DependencyValues) {
        dependencies.date.now = now
        dependencies.miqatService.getRetainedAstronomicalConfig = { nil }
        dependencies.miqatService.getCalculationMethod = { .default }
        dependencies.miqatService.previewMiqatData = MiqatService.liveValue.previewMiqatData
        dependencies.miqatService.calculationMethodChanges = { .finished }
        dependencies.prayerTimesNotificationScheduler.scheduleNotifications = {}
        dependencies.widgetReloader.reloadAll = {}
    }

    /// Persists "use current location" (and the manual location) before the store is created.
    private static func followCurrentLocation(manualLocation: Settings.SelectedLocation?) {
        @Shared(.useCurrentLocation) var useCurrentLocation
        @Shared(.selectedLocation) var selectedLocation
        $useCurrentLocation.withLock { $0 = true }
        $selectedLocation.withLock { $0 = manualLocation }
    }

    private static func state(coordinates: Miqat.Coordinates?) -> CalculationMethodSelectionFeature.State {
        CalculationMethodSelectionFeature.State(
            currentCoordinates: coordinates,
            currentLocationName: coordinates == nil ? nil : "Istanbul"
        )
    }

    private static func preview(_ method: MiqatPrayerTimesCalculationMethod) -> MiqatData {
        let timestamp = now.timeIntervalSince1970 + TimeInterval(TimeZone.current.secondsFromGMT())
        return MiqatService.liveValue.previewMiqatData(timestampSecs: timestamp, method: method)
    }
}
