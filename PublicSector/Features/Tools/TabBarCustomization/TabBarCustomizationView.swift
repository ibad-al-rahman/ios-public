//
//  TabBarCustomizationView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture
import SwiftUI

struct TabBarCustomizationView: View {
    let store: StoreOf<TabBarCustomizationFeature>

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.visiblePinnedTabs) { tab in
                        pinnedRow(tab)
                    }
                    .onMove { store.send(.onMove($0, $1), animation: .default) }
                } header: {
                    Text("tab_bar")
                } footer: {
                    Text("tab_bar_limit \(PinnableTab.maxPinned)")
                }

                Section("more") {
                    ForEach(store.unpinnedTabs) { tab in
                        unpinnedRow(tab)
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("customize_tabs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("done") { store.send(.onTapDone) }
                }
            }
        }
        .onAppear { store.send(.onAppear) }
    }

    private func pinnedRow(_ tab: PinnableTab) -> some View {
        HStack(spacing: Spacing.medium.rawValue) {
            Button {
                store.send(.onUnpin(tab), animation: .default)
            } label: {
                rowIcon("minus.circle.fill", color: .red)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("remove_from_tab_bar")

            Label(tab.titleKey, systemImage: tab.systemImage)
        }
    }

    private func unpinnedRow(_ tab: PinnableTab) -> some View {
        HStack(spacing: Spacing.medium.rawValue) {
            Button {
                store.send(.onPin(tab), animation: .default)
            } label: {
                rowIcon("plus.circle.fill", color: store.canPin ? .green : .gray)
            }
            .buttonStyle(.borderless)
            .disabled(!store.canPin)
            .accessibilityLabel("add_to_tab_bar")

            Label(tab.titleKey, systemImage: tab.systemImage)
        }
    }

    private func rowIcon(_ systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, color)
            .imageScale(.large)
    }
}

#Preview {
    TabBarCustomizationView(store: Store(
        initialState: TabBarCustomizationFeature.State(),
        reducer: TabBarCustomizationFeature.init
    ))
}

#Preview {
    TabBarCustomizationView(store: Store(
        initialState: TabBarCustomizationFeature.State(),
        reducer: TabBarCustomizationFeature.init
    ))
    .arabicEnvironment()
}
