//
//  AppView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import IbadRemoteConfig
import SwiftUI

struct AppView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var store: StoreOf<AppFeature>

    var body: some View {
        content
            .ifLet(store.appearance.colorScheme) { colorScheme, view in
                view.environment(\.colorScheme, colorScheme)
            }
            .onAppear { store.send(.onAppear) }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    store.send(.sceneDidBecomeActive)
                }
            }
    }

    var content: some View {
        TabView(selection: $store.selectedTab) {
            prayerTimesScreen
            toolsScreen
                .featureFlagged(oneOf: .eventsScreen, .qiblaScreen, .fastingLogScreen)
            adhkarScreen
                .featureFlagged(.adhkarScreen)
            settingsScreen
        }
    }

    var prayerTimesScreen: some View {
        PrayerTimesView(store: store.scope(
            state: \.prayerTimes,
            action: \.dependent.prayerTimes
        ))
        .tabItem {
            Label(
                AppFeature.Tab.prayerTimes.localizedStringKey,
                systemImage: "clock"
            )
            .environment(\.symbolVariants, .none)
        }
        .tag(AppFeature.Tab.prayerTimes)
    }

    var toolsScreen: some View {
        ToolsView(store: store.scope(
            state: \.tools,
            action: \.dependent.tools
        ))
        .tabItem {
            Label(
                AppFeature.Tab.tools.localizedStringKey,
                systemImage: "square.grid.2x2"
            )
        }
        .tag(AppFeature.Tab.tools)
    }

    var adhkarScreen: some View {
        AdhkarView(store: store.scope(
            state: \.adhkar,
            action: \.dependent.adhkar
        ))
        .tabItem {
            Label(
                AppFeature.Tab.adhkar.localizedStringKey,
                systemImage: "book.pages"
            )
        }
        .tag(AppFeature.Tab.adhkar)
    }

    var settingsScreen: some View {
        SettingsView(store: store.scope(
            state: \.settings,
            action: \.dependent.settings
        ))
        .tabItem {
            Label(
                AppFeature.Tab.settings.localizedStringKey,
                systemImage: "gear"
            )
        }
        .tag(AppFeature.Tab.settings)
    }
}

extension AppFeature.Tab {
    var localizedStringKey: LocalizedStringKey {
        switch self {
        case .prayerTimes: "prayer_times"
        case .tools: "tools"
        case .settings: "settings"
        case .adhkar: "adhkar"
        }
    }
}

#Preview {
    AppView(store: Store(
        initialState: AppFeature.State(),
        reducer: AppFeature.init
    ))
}

#Preview {
    AppView(store: Store(
        initialState: AppFeature.State(),
        reducer: AppFeature.init
    ))
    .arabicEnvironment()
}
