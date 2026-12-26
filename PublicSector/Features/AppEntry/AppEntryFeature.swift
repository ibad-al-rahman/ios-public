//
//  AppEntryFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 07/12/2024.
//

import ComposableArchitecture
import IbadRemoteConfig
import MiqatKit

@Reducer
struct AppEntryFeature {
    @Dependency(\.remoteConfig) private var remoteConfig
    @Dependency(\.miqatService) private var miqatService

    @ObservableState
    enum State: Equatable {
        case app(AppFeature.State)
        case startup(StartupFeature.State)
        case forceUpdate(ForceUpdateFeature.State)
        case onboarding(OnboardingFeature.State)
    }

    enum Action {
        case onAppear
        case deepLink(RootRoute)

        case app(AppFeature.Action)
        case startup(StartupFeature.Action)
        case forceUpdate(ForceUpdateFeature.Action)
        case onboarding(OnboardingFeature.Action)
    }

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                if remoteConfig.isFlagEnabled(key: .forceUpdate) {
                    state = .forceUpdate(ForceUpdateFeature.State())
                } else if needsOnboarding() {
                    state = .onboarding(OnboardingFeature.State())
                } else {
                    state = .app(AppFeature.State())
                }
                return .none

            case let .deepLink(route):
                // A forced update takes precedence over any deep link.
                guard !remoteConfig.isFlagEnabled(key: .forceUpdate) else { return .none }

                // Make sure we're in the app before routing; a link can arrive while
                // still on the startup screen.
                switch state {
                case .app:
                    break

                case .onboarding:
                    // Setup comes first. Before it's done links can only come from widgets or
                    // intents, since no notifications are scheduled yet.
                    return .none

                case .startup, .forceUpdate:
                    guard !needsOnboarding() else {
                        state = .onboarding(OnboardingFeature.State())
                        return .none
                    }
                    state = .app(AppFeature.State())
                }
                return .send(.app(.reducer(.deepLink(route))))

            case .onboarding(.delegate(.completed)):
                @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
                $hasCompletedOnboarding.withLock { $0 = true }
                state = .app(AppFeature.State())
                return .none

            default:
                return .none
            }
        }
        .ifCaseLet(\.app, action: \.app) { AppFeature() }
        .ifCaseLet(\.startup, action: \.startup) { StartupFeature() }
        .ifCaseLet(\.forceUpdate, action: \.forceUpdate) { ForceUpdateFeature() }
        .ifCaseLet(\.onboarding, action: \.onboarding) { OnboardingFeature() }
    }

    /// Whether onboarding still has to run. The first time this is asked, installs that already
    /// carry a calculation method, location or notification choice (people updating from a version
    /// without onboarding) are marked as onboarded so they never see it.
    private func needsOnboarding() -> Bool {
        @Shared(.hasCompletedOnboarding) var hasCompletedOnboarding: Bool? = nil
        if let hasCompletedOnboarding {
            return !hasCompletedOnboarding
        }

        @SharedReader(.notificationsEnabled) var notificationsEnabled = false
        @SharedReader(.selectedLocation) var selectedLocation: Settings.SelectedLocation? = nil
        let isExistingUser = notificationsEnabled
            || selectedLocation != nil
            || miqatService.getCalculationMethod() != .default
            || miqatService.getRetainedAstronomicalConfig() != nil

        $hasCompletedOnboarding.withLock { $0 = isExistingUser }
        return !isExistingUser
    }
}
