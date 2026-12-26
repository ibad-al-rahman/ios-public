//
//  ToolsView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import SwiftUI

struct ToolsView: View {
    @Bindable var store: StoreOf<ToolsFeature>

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.unpinnedTabs) { tab in
                    NavigationRowView(tab.titleKey, systemName: tab.systemImage)
                        .onTapGesture { store.send(.onTap(tab)) }
                        .featureFlagged(tab)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("edit") { store.send(.onTapEdit) }
                }
            }
            .navigationDestination(
                item: $store.scope(
                    state: \.destination?.adhkar,
                    action: \.dependent.destination.adhkar
                ),
                destination: { AdhkarView(store: $0) }
            )
            .navigationDestination(
                item: $store.scope(
                    state: \.destination?.settings,
                    action: \.dependent.destination.settings
                ),
                destination: { SettingsView(store: $0) }
            )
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
            .sheet(
                item: $store.scope(
                    state: \.destination?.tabBarCustomization,
                    action: \.dependent.destination.tabBarCustomization
                ),
                content: { TabBarCustomizationView(store: $0) }
            )
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { store.send(.onAppear) }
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
