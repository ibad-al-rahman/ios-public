//
//  ToolsView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import IbadRemoteConfig
import SwiftUI

struct ToolsView: View {
    @Bindable var store: StoreOf<ToolsFeature>

    var body: some View {
        NavigationStack {
            List {
                NavigationRowView("events", systemName: "calendar.badge.clock")
                    .onTapGesture { store.send(.onTapEvents) }
                    .featureFlagged(.eventsScreen)

                NavigationRowView("qibla", systemName: Self.qiblaSymbol)
                    .onTapGesture { store.send(.onTapQibla) }
                    .featureFlagged(.qiblaScreen)

                NavigationRowView("fasting_log", systemName: "moon.stars")
                    .onTapGesture { store.send(.onTapFastingLog) }
                    .featureFlagged(.fastingLogScreen)
            }
            .navigationDestination(
                item: $store.scope(
                    state: \.destination?.events,
                    action: \.dependent.destination.events
                ),
                destination: { EventsView(store: $0) }
            )
            .navigationDestination(
                item: $store.scope(
                    state: \.destination?.qibla,
                    action: \.dependent.destination.qibla
                ),
                destination: { QiblaView(store: $0) }
            )
            .navigationDestination(
                item: $store.scope(
                    state: \.destination?.fastingLog,
                    action: \.dependent.destination.fastingLog
                ),
                destination: { FastingLogView(store: $0) }
            )
            .navigationTitle("tools")
        }
        .onAppear { store.send(.onAppear) }
    }

    /// `mecca` ships with iOS 18; earlier versions fall back to a compass direction.
    private static var qiblaSymbol: String {
        if #available(iOS 18, *) {
            return "mecca"
        }
        return "location.north.circle"
    }
}

#Preview {
    ToolsView(store: Store(
        initialState: ToolsFeature.State(),
        reducer: ToolsFeature.init
    ))
}

#Preview {
    ToolsView(store: Store(
        initialState: ToolsFeature.State(),
        reducer: ToolsFeature.init
    ))
    .arabicEnvironment()
}
