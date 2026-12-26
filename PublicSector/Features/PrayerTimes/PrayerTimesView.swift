//
//  PrayerTimesView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import IbadRemoteConfig
import SwiftUI
    
struct PrayerTimesView: View {
    @Bindable var store: StoreOf<PrayerTimesFeature>

    var body: some View {
        VStack(spacing: Spacing.medium) {
            header
            picker
            content
        }
        .background(Color(.systemGroupedBackground))
    }

    private var dailyStore: StoreOf<DailyPrayerTimesFeature> {
        store.scope(state: \.dailyPrayerState, action: \.dependent.dailyPrayer)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                Text("prayer_times")
                    .font(.largeTitle.bold())
                if store.prayerTimesPicker == .daily, !store.dailyPrayerState.calculationNote.isEmpty {
                    Text(store.dailyPrayerState.calculationNote)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: Spacing.none)

            if store.prayerTimesPicker == .daily {
                if store.dailyPrayerState.canResetDate {
                    Button { dailyStore.send(.todayTapped) } label: {
                        Label("today", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }

                ShareLink(item: store.dailyPrayerState.shareableText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title3)
                        .padding(.vertical, Spacing.small)
                }
                .accessibilityLabel(Text("share"))
            }
        }
        .padding(.horizontal)
        .padding(.top, Spacing.standard)
    }

    private var picker: some View {
        Picker(selection: $store.prayerTimesPicker) {
            ForEach(PrayerTimesFeature.PrayerTimesPicker.allCases) {
                Text($0.localizedStringKey).tag($0)
            }
        } label: {
            Text(verbatim: "Picker")
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    @ViewBuilder
    private var content: some View {
        switch store.prayerTimesPicker {
        case .daily:
            dailyPrayer

        case .weekly:
            weeklyPicker
        }
    }

    var dailyPrayer: some View {
        DailyPrayerTimesView(store: dailyStore)
    }

    var weeklyPicker: some View {
        WeeklyPrayerTimesView(store: store.scope(
            state: \.weeklyPrayerState,
            action: \.dependent.weeklyPrayer
        ))
    }
}

extension PrayerTimesFeature.PrayerTimesPicker {
    var localizedStringKey: LocalizedStringKey {
        switch self {
        case .daily: "daily"
        case .weekly: "weekly"
        }
    }
}

#Preview {
    PrayerTimesView(store: Store(
        initialState: PrayerTimesFeature.State(),
        reducer: PrayerTimesFeature.init
    ))
}

#Preview {
    PrayerTimesView(store: Store(
        initialState: PrayerTimesFeature.State(),
        reducer: PrayerTimesFeature.init
    ))
    .arabicEnvironment()
}
