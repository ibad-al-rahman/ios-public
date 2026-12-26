//
//  AppEntryFeatureOnboardingTests.swift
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
struct AppEntryFeatureOnboardingTests {
    private let beirut = Settings.SelectedLocation(name: "Beirut", latitude: 33.89, longitude: 35.50)

    private func makeStore(
        _ initialState: AppEntryFeature.State = .startup(StartupFeature.State())
    ) -> TestStoreOf<AppEntryFeature> {
        TestStore(initialState: initialState) {
            AppEntryFeature()
        } withDependencies: {
            $0.remoteConfig.isFlagEnabled = { _ in false }
            $0.miqatService.getCalculationMethod = { .default }
            $0.miqatService.getRetainedAstronomicalConfig = { nil }
        }
    }

    @Test
    func freshInstallShowsOnboarding() async {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        let store = makeStore()

        await store.send(.onAppear) {
            $0 = .onboarding(OnboardingFeature.State())
        }
        #expect(hasCompletedOnboarding == false)
    }

    @Test
    func existingUserSkipsOnboarding() async {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        @Shared(.selectedLocation) var selectedLocation: Settings.SelectedLocation? = nil
        $selectedLocation.withLock { $0 = beirut }
        let store = makeStore()

        await store.send(.onAppear) {
            $0 = .app(AppFeature.State())
        }
        #expect(hasCompletedOnboarding == true)
    }

    @Test
    func existingUserWithNotificationsSkipsOnboarding() async {
        @Shared(.notificationsEnabled) var notificationsEnabled = false
        $notificationsEnabled.withLock { $0 = true }
        let store = makeStore()

        await store.send(.onAppear) {
            $0 = .app(AppFeature.State())
        }
    }

    @Test
    func completedOnboardingGoesStraightToApp() async {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        $hasCompletedOnboarding.withLock { $0 = true }
        let store = makeStore()

        await store.send(.onAppear) {
            $0 = .app(AppFeature.State())
        }
    }

    @Test
    func resetOnboardingShowsItEvenWithSettings() async {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        @Shared(.selectedLocation) var selectedLocation: Settings.SelectedLocation? = nil
        $hasCompletedOnboarding.withLock { $0 = false }
        $selectedLocation.withLock { $0 = beirut }
        let store = makeStore()

        await store.send(.onAppear) {
            $0 = .onboarding(OnboardingFeature.State())
        }
    }

    @Test
    func finishingOnboardingEntersAppAndRemembersIt() async {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        $hasCompletedOnboarding.withLock { $0 = false }
        let store = makeStore(.onboarding(OnboardingFeature.State()))

        await store.send(.onboarding(.delegate(.completed))) {
            $0 = .app(AppFeature.State())
        }
        #expect(hasCompletedOnboarding == true)
    }

    @Test
    func deepLinkDuringOnboardingIsIgnored() async {
        let store = makeStore(.onboarding(OnboardingFeature.State()))

        await store.send(.deepLink(.prayerTimes))
    }

    @Test
    func deepLinkFromStartupOnFreshInstallShowsOnboarding() async {
        let store = makeStore()

        await store.send(.deepLink(.prayerTimes)) {
            $0 = .onboarding(OnboardingFeature.State())
        }
    }
}
