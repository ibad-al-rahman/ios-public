//
//  NextPrayerWidget.swift
//  PublicSectorWidgetBundle
//
//  Created by Hamza Jadid on 31/12/2026.
//

import ComposableArchitecture
import SwiftUI
import WidgetKit

/// The left side of the medium prayer times widget as a small widget of its own: the dates over
/// the next prayer's countdown.
struct NextPrayerWidget: Widget {
    let kind: String = "NextPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind, provider: PrayerTimeTimelineProvider()
        ) { entry in
            WidgetDateAndNextPrayer(store: Store(
                initialState: WidgetFeature.State(date: entry.date),
                reducer: WidgetFeature.init
            ))
            .dynamicTypeSize(.large)
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("next_prayer")
        .description("view_next_prayer")
        .supportedFamilies([.systemSmall])
    }
}

#Preview(as: .systemSmall) {
    NextPrayerWidget()
} timeline: {
    PrayerTimeEntry(date: .now)
}
