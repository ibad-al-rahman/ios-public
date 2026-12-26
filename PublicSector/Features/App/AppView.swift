//
//  AppView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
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
            ForEach(store.pinnedTabs) { tab in
                NavigationStack { pinnedScreen(tab) }
                    .tabItem {
                        Label(tab.titleKey, systemImage: tab.systemImage)
                    }
                    .tag(AppFeature.Tab.pinned(tab))
                    .featureFlagged(tab)
            }
            toolsScreen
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
                systemImage: "ellipsis"
            )
        }
        .tag(AppFeature.Tab.tools)
    }

    @ViewBuilder
    private func pinnedScreen(_ tab: PinnableTab) -> some View {
        switch tab {
        case .adhkar:
            AdhkarView(store: store.scope(state: \.adhkar, action: \.dependent.adhkar))

        case .settings:
            SettingsView(store: store.scope(state: \.settings, action: \.dependent.settings))

        case .events:
            EventsView(store: store.scope(state: \.events, action: \.dependent.events))

        case .qibla:
            QiblaView(store: store.scope(state: \.qibla, action: \.dependent.qibla))

        case .fastingLog:
            FastingLogView(store: store.scope(state: \.fastingLog, action: \.dependent.fastingLog))
        }
    }
}

extension AppFeature.Tab {
    var localizedStringKey: LocalizedStringKey {
        switch self {
        case .prayerTimes: "prayer_times"
        case let .pinned(tab): tab.titleKey
        case .tools: "more"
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
