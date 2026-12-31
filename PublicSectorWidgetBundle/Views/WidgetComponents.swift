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
        // Reach into the widget's margins so names and times have more room between them.
        .padding(.horizontal, -6)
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

/// A band whose ends are the design's cartouche cap: three stepped lobes leading to a point.
struct WidgetCartouche: Shape {
    /// The size of the cap's drawing, as exported from the design.
    private static let capSize = CGSize(width: 59.81, height: 87.184)

    func path(in rect: CGRect) -> Path {
        let scaleY = rect.height / Self.capSize.height
        // Keep the proportions, unless the band is too short for two full caps.
        let scaleX = min(scaleY, rect.width / 2 / Self.capSize.width)
        let capWidth = Self.capSize.width * scaleX

        let right = Self.cap().applying(CGAffineTransform(
            a: scaleX, b: 0, c: 0, d: scaleY,
            tx: rect.maxX - capWidth, ty: rect.minY
        ))
        // The same cap flipped to point left.
        let left = Self.cap().applying(CGAffineTransform(
            a: -scaleX, b: 0, c: 0, d: scaleY,
            tx: rect.minX + capWidth, ty: rect.minY
        ))
        // Overlap the caps slightly so no seam shows where they meet the body.
        let body = Path(CGRect(
            x: rect.minX + capWidth - 0.5,
            y: rect.minY,
            width: max(rect.width - capWidth * 2 + 1, 0),
            height: rect.height
        ))
        return body.union(right).union(left)
    }

    /// The right-hand cap from the design's SVG, in its own coordinates: flat side at x = 0,
    /// point at x = 59.81. The SVG's near-vertical flat side is closed as a straight line.
    private static func cap() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0.01, y: 0.027))
        path.addCurve(to: CGPoint(x: 16.83, y: 11.431), control1: CGPoint(x: 0.01, y: 0.027), control2: CGPoint(x: 12.869, y: -1.12))
        path.addCurve(to: CGPoint(x: 33.476, y: 25.919), control1: CGPoint(x: 16.83, y: 11.431), control2: CGPoint(x: 31.714, y: 10.461))
        path.addCurve(to: CGPoint(x: 45.85, y: 32.084), control1: CGPoint(x: 33.476, y: 25.919), control2: CGPoint(x: 43.032, y: 25.655))
        path.addCurve(to: CGPoint(x: 59.81, y: 43.603), control1: CGPoint(x: 49.676, y: 40.811), control2: CGPoint(x: 57.256, y: 43.603))
        path.addLine(to: CGPoint(x: 59.81, y: 43.606))
        path.addCurve(to: CGPoint(x: 45.85, y: 55.126), control1: CGPoint(x: 57.256, y: 43.606), control2: CGPoint(x: 49.676, y: 46.397))
        path.addCurve(to: CGPoint(x: 33.476, y: 61.291), control1: CGPoint(x: 43.032, y: 61.555), control2: CGPoint(x: 33.476, y: 61.291))
        path.addCurve(to: CGPoint(x: 16.83, y: 75.779), control1: CGPoint(x: 31.715, y: 76.747), control2: CGPoint(x: 16.83, y: 75.779))
        path.addCurve(to: CGPoint(x: 0.01, y: 87.184), control1: CGPoint(x: 12.87, y: 88.328), control2: CGPoint(x: 0.01, y: 87.184))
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
