//
//  OnboardingFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import IbadAnalytics
import MiqatKit

/// First-launch setup: a welcome screen, then where prayer times are calculated for, then
/// notifications. Every step can be skipped and changed later in Settings. Notifications and widgets
/// are rescheduled by `AppFeature` when the app appears after onboarding, so the steps only persist.
@Reducer
struct OnboardingFeature {
    @Dependency(\.miqatService) private var miqatService
    @Dependency(\.permissions) private var permissions
    @Dependency(\.externalDeepLinks) private var externalDeepLinks

    enum Step: Int, CaseIterable {
        case welcome
        case location
        case notifications
    }

    @ObservableState
    struct State: Equatable {
        var step: Step = .welcome
        @Shared(.notificationsEnabled) var notificationsEnabled = false
        @Shared(.prayerTimesNotifications) var prayerTimesNotifications = Settings.PrayerTimesNotifications()
        @Shared(.adhkarNotifications) var adhkarNotifications = Settings.AdhkarNotifications()

        @Presents var destination: Destination.State?
    }

    enum Action: BaseAction, BindableAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)
        case binding(BindingAction<State>)

        enum ViewAction {
            case onAppear
            /// Moves past the current step, keeping whatever it already has ("Get started",
            /// "Not now", "Continue").
            case nextTapped
            case backTapped
            case beirutTapped
            case elsewhereTapped
            /// "Continue" on the pushed calculation method screen.
            case elsewhereContinueTapped
            case allowNotificationsTapped
        }

        @CasePathable
        enum ReducerAction {
            case notificationPermissionResponse(Result<Bool, any Error>)
        }

        @CasePathable
        enum DelegateAction {
            case completed
        }

        @CasePathable
        enum DependentAction {
            case destination(PresentationAction<Destination.Action>)
        }
    }

    var body: some ReducerOf<Self> {
        AnalyticsReducer { _, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "Onboarding")

            default:
                return .none
            }
        }
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .view(.nextTapped):
                return advance(state: &state)

            case .view(.backTapped):
                if let previous = Step(rawValue: state.step.rawValue - 1) {
                    state.step = previous
                }
                return .none

            case .view(.beirutTapped):
                miqatService.setCalculationMethod(.precomputed(.darElFatwa(.beirut)))
                return advance(state: &state)

            case .view(.elsewhereTapped):
                state.destination = .calculationMethodSelection(CalculationMethodSelectionFeature.State())
                return .none

            case .view(.elsewhereContinueTapped):
                state.destination = nil
                return advance(state: &state)

            case .view(.allowNotificationsTapped):
                return .run { send in
                    switch await permissions.getPushNotificationPermissionStatus() {
                    case .authorized:
                        await send(.reducer(.notificationPermissionResponse(.success(true))))

                    case .notDetermined, .provisional, .ephemeral:
                        await send(.reducer(.notificationPermissionResponse(Result {
                            try await permissions.requestPushNotificationPermission()
                        })))

                    case .denied:
                        await send(.reducer(.notificationPermissionResponse(.success(false))))

                    @unknown default:
                        await send(.reducer(.notificationPermissionResponse(.success(false))))
                    }
                }

            case .reducer(.notificationPermissionResponse(.success(true))):
                state.$notificationsEnabled.withLock { $0 = true }
                // Start with every prayer on; the toggles shown next let the user turn some off.
                state.$prayerTimesNotifications.withLock {
                    $0 = Settings.PrayerTimesNotifications(
                        fajr: true, dhuhr: true, asr: true, maghrib: true, ishaa: true
                    )
                }
                return .none

            case .reducer(.notificationPermissionResponse(.success(false))):
                state.destination = .alert(.unauthorizedNotificationPermission)
                return .none

            case .dependent(.destination(.presented(.alert(.openSettings)))):
                return .run { _ in await externalDeepLinks.appSettings() }

            default:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.dependent.destination) {
            Destination()
        }
    }

    private func advance(state: inout State) -> Effect<Action> {
        guard let next = Step(rawValue: state.step.rawValue + 1) else {
            return .send(.delegate(.completed))
        }
        state.step = next
        return .none
    }
}
