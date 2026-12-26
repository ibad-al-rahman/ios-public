//
//  OnboardingView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import IbadDesign
import SwiftUI

struct OnboardingView: View {
    @Bindable var store: StoreOf<OnboardingFeature>

    var body: some View {
        NavigationStack {
            ZStack {
                Group {
                    switch store.step {
                    case .welcome: welcomePage
                    case .location: locationPage
                    case .notifications: notificationsPage
                    }
                }
                .id(store.step)
                .transition(.opacity)
            }
            .animation(.snappy, value: store.step)
            .toolbar { toolbar }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $store.scope(
                state: \.destination?.calculationMethodSelection,
                action: \.dependent.destination.calculationMethodSelection
            )) { childStore in
                CalculationMethodSelectionView(store: childStore)
                    .safeAreaInset(edge: .bottom) {
                        OnboardingButton("continue", style: .borderedProminent) {
                            store.send(.view(.elsewhereContinueTapped))
                        }
                        .disabled(!childStore.isAstronomicalConfigurable)
                        .padding(Spacing.large)
                        .background(.bar)
                    }
            }
        }
        .onAppear { store.send(.view(.onAppear)) }
        .alert($store.scope(
            state: \.destination?.alert,
            action: \.dependent.destination.alert
        ))
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if store.step != .welcome {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    store.send(.view(.backTapped))
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .accessibilityLabel(Text("back"))
            }
            ToolbarItem(placement: .principal) {
                TourProgressBar(progress: progress)
                    .frame(width: 120)
            }
        }
    }

    /// Position through the setup steps after the welcome screen.
    private var progress: Double {
        let steps = OnboardingFeature.Step.allCases.count - 1
        return Double(store.step.rawValue) / Double(steps)
    }

    private var welcomePage: some View {
        OnboardingPage(title: "onboarding_welcome_title", message: "onboarding_welcome_message") {
            Image("MultiColorLogo")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 160, maxHeight: 160)
        } content: {
            EmptyView()
        } actions: {
            OnboardingButton("get_started", style: .borderedProminent) {
                store.send(.view(.nextTapped))
            }
        }
    }

    private var locationPage: some View {
        OnboardingPage(title: "onboarding_location_title", message: "onboarding_location_message") {
            OnboardingIcon(systemName: "mappin.and.ellipse")
        } content: {
            VStack(spacing: Spacing.medium) {
                OnboardingOptionButton(
                    systemImage: "building.columns",
                    title: "beirut",
                    subtitle: "onboarding_beirut_subtitle"
                ) {
                    store.send(.view(.beirutTapped))
                }
                OnboardingOptionButton(
                    systemImage: "location",
                    title: "onboarding_elsewhere",
                    subtitle: "onboarding_elsewhere_subtitle"
                ) {
                    store.send(.view(.elsewhereTapped))
                }
            }
        } actions: {
            OnboardingButton("not_now", style: .borderless) {
                store.send(.view(.nextTapped))
            }
        }
    }

    private var notificationsPage: some View {
        OnboardingPage(title: "onboarding_notifications_title", message: "onboarding_notifications_message") {
            OnboardingIcon(systemName: "bell.badge")
        } content: {
            if store.notificationsEnabled {
                notificationToggles
            }
        } actions: {
            if store.notificationsEnabled {
                OnboardingButton("continue", style: .borderedProminent) {
                    store.send(.view(.nextTapped))
                }
            } else {
                OnboardingButton("allow_notifications", style: .borderedProminent) {
                    store.send(.view(.allowNotificationsTapped))
                }
                OnboardingButton("not_now", style: .borderless) {
                    store.send(.view(.nextTapped))
                }
            }
        }
    }

    private var notificationToggles: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            OnboardingToggleGroup("prayer_notifications") {
                Toggle("fajr", isOn: $store.prayerTimesNotifications.fajr)
                Toggle("dhuhr", isOn: $store.prayerTimesNotifications.dhuhr)
                Toggle("asr", isOn: $store.prayerTimesNotifications.asr)
                Toggle("maghrib", isOn: $store.prayerTimesNotifications.maghrib)
                Toggle("ishaa", isOn: $store.prayerTimesNotifications.ishaa)
            }
            OnboardingToggleGroup("adhkar") {
                Toggle("morning_adhkar", isOn: $store.adhkarNotifications.morningEnabled)
                Toggle("evening_adhkar", isOn: $store.adhkarNotifications.eveningEnabled)
            }
            Text("onboarding_notifications_footer")
                .font(.text(.footnote))
                .foregroundStyle(.secondary)
        }
    }
}

/// Shared layout for an onboarding step: a hero, a title and message, optional content, and the
/// step's buttons pinned to the bottom.
private struct OnboardingPage<Hero: View, Content: View, Actions: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    @ViewBuilder let hero: Hero
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.extraLarge) {
                hero
                    .padding(.top, Spacing.extraExtraLarge)

                VStack(spacing: Spacing.medium) {
                    Text(title)
                        .font(.text(.largeTitle, weight: .bold))
                    Text(message)
                        .font(.text(.body))
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)

                content
            }
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.large)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Spacing.medium) {
                actions
            }
            .padding(Spacing.large)
            .background(Color(.systemBackground))
        }
    }
}

private struct OnboardingIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 64))
            .foregroundStyle(Color.accentColor)
            .frame(height: 120)
    }
}

/// A full-width step button; `.borderedProminent` for the main action, `.borderless` for "Not now".
private struct OnboardingButton<Style: PrimitiveButtonStyle>: View {
    let title: LocalizedStringKey
    let style: Style
    let action: () -> Void

    init(_ title: LocalizedStringKey, style: Style, action: @escaping () -> Void) {
        self.title = title
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.text(.headline))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(style)
        .controlSize(.large)
    }
}

private struct OnboardingOptionButton: View {
    let systemImage: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 36)

                VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                    Text(title)
                        .font(.text(.headline))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.text(.subheadline))
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)

                Spacer(minLength: Spacing.small)

                Image(systemName: "chevron.forward")
                    .foregroundStyle(.tertiary)
            }
            .padding(Spacing.large)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct OnboardingToggleGroup<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.standard) {
            Text(title)
                .font(.text(.footnote))
                .foregroundStyle(.secondary)

            VStack(spacing: Spacing.medium) {
                content
            }
            .padding(Spacing.large)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
        }
    }
}

#Preview {
    OnboardingView(store: Store(
        initialState: OnboardingFeature.State(),
        reducer: OnboardingFeature.init
    ))
}

#Preview {
    OnboardingView(store: Store(
        initialState: OnboardingFeature.State(),
        reducer: OnboardingFeature.init
    ))
    .arabicEnvironment()
}
