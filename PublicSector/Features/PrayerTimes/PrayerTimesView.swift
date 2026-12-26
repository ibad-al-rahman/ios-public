//
//  PrayerTimesView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import IbadDesign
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

    private var weeklyStore: StoreOf<WeeklyPrayerTimesFeature> {
        store.scope(state: \.weeklyPrayerState, action: \.dependent.weeklyPrayer)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                Text("prayer_times")
                    .font(.text(.largeTitle, weight: .bold))
                if store.prayerTimesPicker == .daily, !store.dailyPrayerState.calculationNote.isEmpty {
                    Text(store.dailyPrayerState.calculationNote)
                        .font(.text(.footnote))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: Spacing.none)

            switch store.prayerTimesPicker {
            case .daily:
                ShareLink(item: store.dailyPrayerState.shareableText) {
                    shareIcon
                }
                .accessibilityLabel(Text("share"))

            case .weekly:
                if !weeklyStore.week.isEmpty {
                    weeklyShareButton
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, Spacing.standard)
    }

    private var shareIcon: some View {
        Image(systemName: "square.and.arrow.up")
            .font(.text(.title3))
            .padding(.vertical, Spacing.small)
    }

    private var weeklyShareButton: some View {
        // The snapshot is built lazily inside the render closure, so tapping —
        // not every header redraw — is what triggers the (main-actor) render.
        // The reducer runs it off the current run-loop turn to keep the tap snappy.
        let week = weeklyStore.week
        let note = weeklyStore.calculationNote
        return Button {
            weeklyStore.send(.shareTapped(render: {
                BrandedWeeklyPrayerTimesView(week: week, calculationNote: note, rounded: false).snapshot()
            }))
        } label: {
            if weeklyStore.isRenderingShareImage {
                ProgressView()
                    .padding(.vertical, Spacing.small)
            } else {
                shareIcon
            }
        }
        .disabled(weeklyStore.isRenderingShareImage)
        .accessibilityLabel(Text("share"))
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
        WeeklyPrayerTimesView(store: weeklyStore)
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
