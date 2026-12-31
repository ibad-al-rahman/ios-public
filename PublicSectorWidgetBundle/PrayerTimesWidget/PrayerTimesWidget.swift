//
//  PrayerTimesWidget.swift
//  PublicSector
//
//  Created by Hamza Jadid on 04/01/2025.
//

import ComposableArchitecture
import MiqatKit
import SwiftUI
import WidgetKit

struct PrayerTimeTimelineProvider: TimelineProvider {
    @Dependency(\.miqatService) var miqatService

    func placeholder(in context: Context) -> PrayerTimeEntry {
        PrayerTimeEntry(date: .now)
    }

    func getSnapshot(
        in context: Context, completion: @escaping (PrayerTimeEntry) -> ()
    ) {
        completion(PrayerTimeEntry(date: .now))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<PrayerTimeEntry>) -> ()
    ) {
        Task {
            completion(await CurrentLocationRefresh.timeline(entries: getPrayerTimesSequnce))
        }
    }

    func getPrayerTimesSequnce() -> [PrayerTimeEntry] {
        let now = Date.now
        let tzOffset = TimeZone.current.secondsFromGMT()
        let todayTimestamp = now.timeIntervalSince1970 + TimeInterval(tzOffset)

        let todayData = miqatService.getMiqatData(timestampSecs: todayTimestamp)
        let prayerTimes = DayPrayerTimes(from: todayData)

        let tomorrowMidnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86400))

        return [
            [PrayerTimeEntry(date: now)],
            prayerTimes.sorted.filter { now < $0 }.map(PrayerTimeEntry.init),
            [PrayerTimeEntry(date: tomorrowMidnight)]
        ]
        .flatMap { $0 }
    }
}

struct PrayerTimeEntry: TimelineEntry {
    let date: Date
}

struct PrayerTimesWidget: Widget {
    let kind: String = "PrayerTimesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind, provider: PrayerTimeTimelineProvider()
        ) { entry in
            if #available(iOS 17.0, *) {
                PrayerTimesWidgetView(store: Store(
                    initialState: WidgetFeature.State(date: entry.date),
                    reducer: WidgetFeature.init
                ))
                .containerBackground(.background, for: .widget)
            } else {
                PrayerTimesWidgetView(store: Store(
                    initialState: WidgetFeature.State(date: entry.date),
                    reducer: WidgetFeature.init
                ))
                .padding()
                .background()
            }
        }
        .configurationDisplayName("prayer_times")
        .description("view_prayer_times")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

#Preview(as: .systemSmall) {
    PrayerTimesWidget()
} timeline: {
    PrayerTimeEntry(date: .now)
}

#Preview(as: .systemMedium) {
    PrayerTimesWidget()
} timeline: {
    PrayerTimeEntry(date: .now)
}

#Preview(as: .systemLarge) {
    PrayerTimesWidget()
} timeline: {
    PrayerTimeEntry(date: .now)
}
