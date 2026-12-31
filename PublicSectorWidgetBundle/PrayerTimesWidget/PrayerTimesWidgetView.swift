//
//  PrayerTimesWidgetView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 04/01/2025.
//

import ComposableArchitecture
import SwiftUI
import WidgetKit

struct PrayerTimesWidgetView: View {
    let store: StoreOf<WidgetFeature>
    @Environment(\.widgetFamily) var widgetFamily

    var body: some View {
        content
            .dynamicTypeSize(.large)
    }

    @ViewBuilder
    private var content: some View {
        switch widgetFamily {
        case .systemSmall:
            smallContent

        case .systemMedium:
            mediumContent

        case .systemLarge:
            largeContent

        case .accessoryRectangular:
            accessoryRectangularContent

        default:
            EmptyView()
        }
    }

    // MARK: - Small

    /// The right side of the medium widget on its own; the left side is the "Next prayer" widget.
    private var smallContent: some View {
        WidgetPrayerList(store: store)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Medium

    private var mediumContent: some View {
        HStack(spacing: 12) {
            WidgetDateAndNextPrayer(store: store)

            Divider()

            WidgetPrayerList(store: store)
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Large

    private var largeContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: store.prayerTimes.hijri)
                        .font(.subheadline.bold())
                    Text(store.date, format: .dateTime.weekday(.wide).day().month(.wide).year())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 0) {
                    WidgetNextPrayerLabel(prayer: store.upcomingPrayer)
                    WidgetCountdown(date: store.upcomingPrayerDate, font: .headline)
                        .multilineTextAlignment(.trailing)
                }
            }

            WidgetPrayerList(store: store, font: .footnote, rowPadding: 3)

            if !store.reminders.isEmpty {
                Divider()

                // Two rows are all that fit under the prayer list.
                ForEach(store.reminders.prefix(2)) { reminder in
                    WidgetReminderRow(reminder: reminder)
                }
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Lock screen

    private var accessoryRectangularContent: some View {
        HStack {
            Image(systemName: store.upcomingPrayer.symbol)
            Spacer()
            VStack(alignment: .leading) {
                Text(store.upcomingPrayer.localizedStringKey)
                    .bold()

                Text(
                    store.upcomingPrayerDate,
                    format: .dateTime.hour().minute()
                )
                .bold()

                HStack(spacing: 0) {
                    Text("after_label_capitalized")
                    Text(verbatim: " ")
                    Text(store.upcomingPrayerDate, style: .timer)
                        .monospacedDigit()
                }
            }
        }
    }
}
