//
//  OnboardingFeatureTests.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import MiqatKit
import Testing
@testable import PublicSector

@MainActor
@Suite
struct OnboardingFeatureTests {
    private func state(at step: OnboardingFeature.Step) -> OnboardingFeature.State {
        var state = OnboardingFeature.State()
        state.step = step
        return state
    }

    @Test
    func getStartedMovesToLocation() async {
        let store = TestStore(initialState: OnboardingFeature.State()) {
            OnboardingFeature()
        }

        await store.send(.view(.nextTapped)) {
            $0.step = .location
        }
    }

    @Test
    func backReturnsToPreviousStep() async {
        let store = TestStore(initialState: state(at: .location)) {
            OnboardingFeature()
        }

        await store.send(.view(.backTapped)) {
            $0.step = .welcome
        }
    }

    @Test
    func beirutSelectsDarElFatwaAndMovesToNotifications() async {
        let savedMethod = LockIsolated<MiqatPrayerTimesCalculationMethod?>(nil)
        let store = TestStore(initialState: state(at: .location)) {
            OnboardingFeature()
        } withDependencies: {
            $0.miqatService.setCalculationMethod = { savedMethod.setValue($0) }
        }

        await store.send(.view(.beirutTapped)) {
            $0.step = .notifications
        }
        #expect(savedMethod.value == .precomputed(.darElFatwa(.beirut)))
    }

    @Test
    func elsewhereOpensMethodSelectionThenContinues() async {
        let store = TestStore(initialState: state(at: .location)) {
            OnboardingFeature()
        }

        await store.send(.view(.elsewhereTapped)) {
            $0.destination = .calculationMethodSelection(CalculationMethodSelectionFeature.State())
        }
        await store.send(.view(.elsewhereContinueTapped)) {
            $0.destination = nil
            $0.step = .notifications
        }
    }

    @Test
    func skippingLocationKeepsTheMethod() async {
        let store = TestStore(initialState: state(at: .location)) {
            OnboardingFeature()
        }

        // `setCalculationMethod` is unimplemented here, so calling it would fail the test.
        await store.send(.view(.nextTapped)) {
            $0.step = .notifications
        }
    }

    @Test
    func allowingNotificationsEnablesEveryPrayer() async {
        let store = TestStore(initialState: state(at: .notifications)) {
            OnboardingFeature()
        } withDependencies: {
            $0.permissions.getPushNotificationPermissionStatus = { .notDetermined }
            $0.permissions.requestPushNotificationPermission = { true }
        }

        await store.send(.view(.allowNotificationsTapped))
        await store.receive(\.reducer.notificationPermissionResponse.success) {
            $0.$notificationsEnabled.withLock { $0 = true }
            $0.$prayerTimesNotifications.withLock {
                $0 = Settings.PrayerTimesNotifications(
                    fajr: true, dhuhr: true, asr: true, maghrib: true, ishaa: true
                )
            }
        }
    }

    @Test
    func allowingNotificationsWhenDeniedShowsAlert() async {
        let store = TestStore(initialState: state(at: .notifications)) {
            OnboardingFeature()
        } withDependencies: {
            $0.permissions.getPushNotificationPermissionStatus = { .denied }
        }

        await store.send(.view(.allowNotificationsTapped))
        await store.receive(\.reducer.notificationPermissionResponse.success) {
            $0.destination = .alert(.unauthorizedNotificationPermission)
        }
    }

    @Test
    func requestFailureLeavesNotificationsOff() async {
        struct PermissionError: Error {}
        let store = TestStore(initialState: state(at: .notifications)) {
            OnboardingFeature()
        } withDependencies: {
            $0.permissions.getPushNotificationPermissionStatus = { .notDetermined }
            $0.permissions.requestPushNotificationPermission = { throw PermissionError() }
        }

        await store.send(.view(.allowNotificationsTapped))
        await store.receive(\.reducer.notificationPermissionResponse.failure)
    }

    @Test
    func finishingLastStepCompletes() async {
        let store = TestStore(initialState: state(at: .notifications)) {
            OnboardingFeature()
        }

        await store.send(.view(.nextTapped))
        await store.receive(\.delegate.completed)
    }
}
