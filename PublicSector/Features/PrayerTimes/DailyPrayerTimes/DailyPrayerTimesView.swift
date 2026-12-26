//
//  DailyPrayerTimesView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import IbadDesign
import SwiftUI

struct DailyPrayerTimesView: View {
    @Environment(\.scenePhase) var scenePhase
    @Bindable var store: StoreOf<DailyPrayerTimesFeature>

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                dateNavigator
                timings
                events
            }
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.large)
        }
        .background(Color(.systemGroupedBackground))
        .sheet(isPresented: $store.isDatePickerPresented) {
            datePickerSheet
        }
        .onAppear { store.send(.onAppear) }
        .onDisappear { store.send(.onDisappear) }
        .onChange(of: scenePhase) { (oldPhase, newPhase) in
            if newPhase == .active {
                store.send(.onAppear)
            }
        }
    }

    // MARK: - Date
    private var dateNavigator: some View {
        HStack {
            Button { store.send(.previousDayTapped) } label: {
                Image(systemName: "chevron.backward")
                    .padding(Spacing.standard)
            }
            .accessibilityLabel(Text("previous_day"))

            Spacer()

            VStack(spacing: Spacing.extraExtraSmall) {
                Button { store.isDatePickerPresented = true } label: {
                    Text(store.date, format: .dateTime.weekday(.wide).day().month(.wide))
                        .font(.text(.headline))
                }
                .accessibilityValue(Text(store.dayInfo.hijri))

                HStack(spacing: Spacing.extraSmall) {
                    Button { store.isDatePickerPresented = true } label: {
                        Text(store.dayInfo.hijri)
                            .foregroundStyle(.secondary)
                    }
                    // Read as the date button's value instead.
                    .accessibilityHidden(true)

                    if store.canResetDate {
                        Text(verbatim: "·")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        backToTodayButton
                    }
                }
                .font(.text(.subheadline))
            }
            .buttonStyle(.plain)

            Spacer()

            Button { store.send(.nextDayTapped) } label: {
                Image(systemName: "chevron.forward")
                    .padding(Spacing.standard)
            }
            .accessibilityLabel(Text("next_day"))
        }
        .foregroundStyle(.primary)
        .padding(.top, Spacing.standard)
    }

    /// The link is small, so the tappable area reaches past it: the label is padded to about 44pt
    /// tall and the negative padding takes that space back out of the layout.
    private var backToTodayButton: some View {
        let slop = EdgeInsets(top: 12, leading: 8, bottom: 12, trailing: 8)
        return Button { store.send(.todayTapped) } label: {
            HStack(spacing: Spacing.extraExtraSmall) {
                Image(systemName: "arrow.counterclockwise")
                    .imageScale(.small)
                Text("back_to_today")
            }
            .font(.text(.body, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .padding(slop)
                .contentShape(Rectangle())
        }
        .padding(EdgeInsets(top: -slop.top, leading: -slop.leading, bottom: -slop.bottom, trailing: -slop.trailing))
    }

    private var datePickerSheet: some View {
        DatePicker(
            "date",
            selection: $store.date,
            displayedComponents: [.date]
        )
        .datePickerStyle(.graphical)
        .padding()
        .presentationDetents([.medium])
    }

    // MARK: - Timings

    private var timings: some View {
        VStack(spacing: Spacing.none) {
            ForEach(store.prayerRows) { row in
                PrayerRowView(row: row)
            }
        }
        .padding(.vertical, Spacing.standard)
        .card()
    }

    // MARK: - Events & reminders

    @ViewBuilder
    private var events: some View {
        if store.fastingRecommendation != nil || !store.events.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.standard) {
                Text("events_and_reminders")
                    .font(.text(.subheadline, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Spacing.extraSmall)

                VStack(alignment: .leading, spacing: Spacing.none) {
                    if let recommendation = store.fastingRecommendation {
                        row(
                            systemImage: "lightbulb",
                            tint: .orange,
                            title: recommendation.reasons.map(\.string).joined(separator: " · "),
                            subtitle: subtitle(for: recommendation)
                        )
                    }
                    ForEach(store.events) { event in
                        if store.fastingRecommendation != nil || event.id != store.events.first?.id {
                            Divider()
                        }
                        row(
                            systemImage: "moon",
                            tint: .accentColor,
                            title: event.event.string,
                            subtitle: subtitle(for: event)
                        )
                    }
                }
                .padding(.horizontal, Spacing.large)
                .card()
            }
        }
    }

    private func row(systemImage: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: systemImage)
                .font(.text(.subheadline))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                Text(title)
                    .font(.text(.headline))
                Text(subtitle)
                    .font(.text(.footnote))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: Spacing.none)
        }
        .padding(.vertical, Spacing.medium)
    }

    /// "1 Ramadan · Today" for today's events, "27 Rajab · in 15 days" for the next one.
    private func subtitle(for event: DayEvent) -> String {
        var parts = [event.hijriDayMonth]
        if event.daysAway > 0 {
            parts.append(Self.relativeFormatter.localizedString(from: DateComponents(day: event.daysAway)))
        } else if store.isToday {
            parts.append(String(localized: "today"))
        }
        return parts.joined(separator: " · ")
    }

    /// "13 Rajab · tomorrow · recommended to fast", or without the "when" for the selected day itself.
    private func subtitle(for recommendation: FastingRecommendation) -> String {
        var parts = [recommendation.hijriDayMonth]
        if recommendation.daysAway > 0 {
            parts.append(Self.relativeFormatter.localizedString(from: DateComponents(day: recommendation.daysAway)))
        }
        parts.append(String(localized: "recommended_to_fast"))
        return parts.joined(separator: " · ")
    }

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        formatter.formattingContext = .middleOfSentence
        return formatter
    }()
}

private struct PrayerRowView: View {
    let row: PrayerRow

    var body: some View {
        switch row.status {
        case .upcoming:
            plain.foregroundStyle(.primary)

        case .past:
            plain.foregroundStyle(.secondary)

        case let .current(until, progress):
            VStack(spacing: Spacing.medium) {
                HStack {
                    VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                        Text(row.prayer.localizedStringKey)
                            .font(.text(.headline))
                        Text("now_until \(until.formatted(date: .omitted, time: .shortened))")
                            .font(.text(.caption))
                            .foregroundStyle(Color.accentColor)
                    }
                    Spacer()
                    time.font(.text(.headline))
                }
                ProgressView(value: min(max(progress, 0), 1))
                    .tint(Color.accentColor)
            }
            // Inset from the card on its own rounded shape; the inner padding keeps the text
            // aligned with the other rows.
            .padding(.horizontal, Spacing.standard)
            .padding(.vertical, Spacing.medium)
            .background(
                Color.accentColor.opacity(0.1),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .padding(.horizontal, Spacing.standard)

        case let .next(remaining):
            HStack {
                VStack(alignment: .leading, spacing: Spacing.extraExtraSmall) {
                    Text(row.prayer.localizedStringKey)
                    Text("next_in \(countdown(remaining: remaining))")
                        .font(.text(.caption))
                        .monospacedDigit()
                        .foregroundStyle(Color.accentColor)
                }
                Spacer()
                time
            }
            .padding(.horizontal, Spacing.large)
            .padding(.vertical, Spacing.standard)
        }
    }

    private var plain: some View {
        HStack {
            Text(row.prayer.localizedStringKey)
            Spacer()
            time
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
    }

    private var time: some View {
        Text(row.time, format: .dateTime.hour().minute())
            .monospacedDigit()
    }

    /// A system countdown to the row's time, like the widget's: "1:37:12", or "37:12" under an
    /// hour. SwiftUI ticks it every second by itself and it stops at zero.
    private func countdown(remaining: TimeInterval) -> Text {
        let start = row.time.addingTimeInterval(-max(remaining, 0))
        return Text(timerInterval: start...row.time, countsDown: true)
    }
}

private extension View {
    func card() -> some View {
        background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

#Preview {
    DailyPrayerTimesView(store: Store(
        initialState: DailyPrayerTimesFeature.State(),
        reducer: DailyPrayerTimesFeature.init
    ))
}

#Preview {
    DailyPrayerTimesView(store: Store(
        initialState: DailyPrayerTimesFeature.State(),
        reducer: DailyPrayerTimesFeature.init
    ))
    .arabicEnvironment()
}
