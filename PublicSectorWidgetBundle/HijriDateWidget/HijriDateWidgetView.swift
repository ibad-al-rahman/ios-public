//
//  HijriDateWidgetView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 04/01/2025.
//

import ComposableArchitecture
import SwiftUI
import WidgetKit

struct HijriDateWidgetView: View {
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

        case .accessoryRectangular:
            accessoryRectangularContent

        default:
            EmptyView()
        }
    }

    private var smallContent: some View {
        WidgetDateAndNextPrayer(store: store)
    }

    private var accessoryRectangularContent: some View {
        HStack {
            Image(systemName: "moon")
            VStack(alignment: .leading) {
                HStack {
                    Text(store.prayerTimes.hijriDay)
                    Text(store.prayerTimes.hijriMonth)
                        .bold()
                }
                Text(store.prayerTimes.hijriYear)
            }
        }
    }
}
