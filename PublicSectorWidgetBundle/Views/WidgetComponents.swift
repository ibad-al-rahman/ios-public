//
//  WidgetComponents.swift
//  PublicSectorWidgetBundle
//
//  Created by Hamza Jadid on 30/12/2026.
//

import ComposableArchitecture
import SwiftUI
import WidgetKit

/// The day's six prayers, with the current one highlighted.
struct WidgetPrayerList: View {
    let store: StoreOf<WidgetFeature>
    var font: Font = .caption
    var rowPadding: CGFloat = 2

    var body: some View {
        VStack(spacing: 0) {
            row(.fajr, time: store.prayerTimes.fajr)
            row(.sunrise, time: store.prayerTimes.sunrise)
            row(.dhuhr, time: store.prayerTimes.dhuhr)
            row(.asr, time: store.prayerTimes.asr)
            row(.maghrib, time: store.prayerTimes.maghrib)
            row(.ishaa, time: store.prayerTimes.ishaa)
        }
        .font(font)
    }

    @ViewBuilder
    private func row(_ prayer: Prayer, time: Date) -> some View {
        let isCurrent = store.currentPrayer == prayer
        HStack {
            Text(prayer.localizedStringKey)
            Spacer(minLength: 4)
            Text(time, format: .dateTime.hour().minute())
                .monospacedDigit()
                .foregroundStyle(isCurrent ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
        }
        .lineLimit(1)
        .padding(.vertical, rowPadding)
        // Wide enough to keep the text clear of the cartouche's pointed ends.
        .padding(.horizontal, 10)
        .if(isCurrent) {
            $0
                .bold()
                .foregroundStyle(.white)
                .background(WidgetCartouche().fill(.accent))
                .widgetAccentable()
        }
    }
}

/// A band with pointed, ogee-curved ends, like the cartouches of Arabic ornament.
struct WidgetCartouche: Shape {
    func path(in rect: CGRect) -> Path {
        // How far each end reaches in from its tip.
        let depth = min(rect.height * 0.45, rect.width / 4)
        let midY = rect.midY

        var path = Path()
        path.move(to: CGPoint(x: rect.minX + depth, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - depth, y: rect.minY))
        // Each quarter is an S-curve: it leaves the edge level, swells outwards, then sweeps
        // in to meet its mirror at the tip.
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: midY),
            control1: CGPoint(x: rect.maxX - depth * 0.2, y: rect.minY),
            control2: CGPoint(x: rect.maxX - depth * 0.7, y: midY)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX - depth, y: rect.maxY),
            control1: CGPoint(x: rect.maxX - depth * 0.7, y: midY),
            control2: CGPoint(x: rect.maxX - depth * 0.2, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + depth, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: midY),
            control1: CGPoint(x: rect.minX + depth * 0.2, y: rect.maxY),
            control2: CGPoint(x: rect.minX + depth * 0.7, y: midY)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + depth, y: rect.minY),
            control1: CGPoint(x: rect.minX + depth * 0.7, y: midY),
            control2: CGPoint(x: rect.minX + depth * 0.2, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

/// "12 Rajab 1448" over "Mon, 21 Dec", as the medium and small widgets show the date.
struct WidgetDateHeader: View {
    let store: StoreOf<WidgetFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: store.prayerTimes.hijri)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(store.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

/// The Hijri and Gregorian dates over the next prayer's countdown: the left side of the medium
/// widget, and the whole of the small "Next prayer" widget.
struct WidgetDateAndNextPrayer: View {
    let store: StoreOf<WidgetFeature>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetDateHeader(store: store)

            Spacer(minLength: 0)

            WidgetNextPrayerLabel(prayer: store.upcomingPrayer)
            WidgetCountdown(date: store.upcomingPrayerDate, font: .title2.bold())
            WidgetUpcomingTime(store: store)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// "Fajr in", read with the countdown under it.
struct WidgetNextPrayerLabel: View {
    let prayer: Prayer

    var body: some View {
        Text("widget_prayer_in \(Text(prayer.localizedStringKey))")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.accent)
            .widgetAccentable()
            .lineLimit(1)
    }
}

/// A live countdown to the upcoming prayer, e.g. "6:04:12".
struct WidgetCountdown: View {
    let date: Date
    var font: Font = .title.bold()

    var body: some View {
        // Date-styled text is laid out at its widest possible value, so let it shrink rather
        // than truncate in the small widget.
        Text(date, style: .timer)
            .font(font)
            .monospacedDigit()
            .foregroundStyle(.accent)
            .widgetAccentable()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

/// "5:01 AM", or "5:01 AM · tomorrow" when the upcoming prayer is tomorrow's fajr.
struct WidgetUpcomingTime: View {
    let store: StoreOf<WidgetFeature>

    var body: some View {
        Text(verbatim: text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }

    private var text: String {
        let time = store.upcomingPrayerDate.formatted(date: .omitted, time: .shortened)
        guard store.isUpcomingPrayerTomorrow else { return time }
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.formattingContext = .middleOfSentence
        return "\(time) · \(formatter.localizedString(from: DateComponents(day: 1)))"
    }
}

/// An event or recommended fast with its icon, for the large widget.
struct WidgetReminderRow: View {
    let reminder: WidgetReminder

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: reminder.systemImage)
                .font(.caption2)
                .foregroundStyle(reminder.tint)
                .frame(width: 24, height: 24)
                .background(reminder.tint.opacity(0.12), in: Circle())
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: reminder.title)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                // A fast's description is a full sentence, as in the app.
                Text(verbatim: reminder.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
    }
}

extension WidgetReminder {
    var systemImage: String {
        switch kind {
        case .fast: "lightbulb"
        case .event: "moon"
        }
    }

    var tint: Color {
        switch kind {
        case .fast: .orange
        case .event: .accent
        }
    }
}
