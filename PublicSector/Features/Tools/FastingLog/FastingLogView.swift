//
//  FastingLogView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import IbadDesign
import MiqatKit
import SwiftUI

struct FastingLogView: View {
    let store: StoreOf<FastingLogFeature>

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large.rawValue) {
                if let ramadan = store.ramadan {
                    Text(ramadanTitle(ramadan))
                        .font(.text(.footnote, weight: .semibold))
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                }

                ramadanContent
            }
            .padding(.large)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("fasting_log")
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.selection, trigger: store.log)
        .onAppear { store.send(.onAppear) }
    }

    private func ramadanTitle(_ ramadan: MiqatRamadan) -> LocalizedStringKey {
        if let day = ramadan.currentDay {
            return "fasting_ramadan_day \(day) \(ramadan.hijriYear)"
        }
        return "fasting_ramadan_year \(ramadan.hijriYear)"
    }

    @ViewBuilder
    private var ramadanContent: some View {
        HStack(spacing: Spacing.medium.rawValue) {
            StatCard(value: store.fastedCount, label: "fasting_fasted")
            StatCard(value: store.missedCount, label: "fasting_missed", tint: .missed)
            StatCard(value: store.upcomingCount, label: "fasting_to_go")
        }

        if let ramadan = store.ramadan {
            RamadanCalendarView(
                ramadan: ramadan,
                status: { store.state.status(ofDay: $0) },
                onTapDay: { store.send(.onTapDay($0)) }
            )
            .padding(.medium)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
        }

        Text("fasting_tap_hint")
            .font(.text(.footnote))
            .foregroundStyle(.secondary)

        owedCard
    }

    private var owedCard: some View {
        HStack {
            Text("fasting_total_to_make_up")
                .foregroundStyle(.secondary)
            Spacer()
            Text(store.log.totalMissedCount, format: .number)
                .font(.text(.title2, weight: .bold))
                .foregroundStyle(store.log.totalMissedCount > 0 ? Color.missed : .primary)
                .contentTransition(.numericText())
        }
        .padding(.large)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
        .animation(.snappy, value: store.log.totalMissedCount)
    }
}

private extension Color {
    /// Missed fasts.
    static let missed = Color.orange
}

private struct StatCard: View {
    let value: Int
    let label: LocalizedStringKey
    var tint: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.extraSmall.rawValue) {
            Text(value, format: .number)
                .font(.text(.title2, weight: .bold))
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            Text(label)
                .font(.text(.footnote))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.medium)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
        .animation(.snappy, value: value)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        FastingLogView(store: .preview)
    }
}

#Preview {
    NavigationStack {
        FastingLogView(store: .preview)
    }
    .arabicEnvironment()
}

private extension StoreOf<FastingLogFeature> {
    static var preview: StoreOf<FastingLogFeature> {
        Store(initialState: FastingLogFeature.State()) {
            FastingLogFeature()
        } withDependencies: {
            $0.miqatService.getLatestRamadan = { _ in
                MiqatRamadan(hijriYear: 1447, dayCount: 30, currentDay: 14)
            }
        }
    }
}
