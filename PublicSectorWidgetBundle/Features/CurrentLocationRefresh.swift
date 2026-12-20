//
//  CurrentLocationRefresh.swift
//  PublicSectorWidgetBundle
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Foundation
import MiqatKit
import WidgetKit

/// Keeps widget timelines following the device location when the user opted into it in the app.
enum CurrentLocationRefresh {
    /// While following the device location, timelines are refreshed this often so a traveller's
    /// widget catches up without the app being opened.
    private static let refreshInterval: TimeInterval = 60 * 60

    /// Moves the persisted coordinates to the current location, then builds the timeline from
    /// `entries` so it is computed for where the user is now.
    static func timeline<Entry: TimelineEntry>(entries: () -> [Entry]) async -> Timeline<Entry> {
        @Dependency(\.miqatService) var miqatService
        @Dependency(\.currentLocation) var currentLocation
        @Shared(.useCurrentLocation) var useCurrentLocation
        _ = await miqatService.syncWithCurrentLocation(using: currentLocation)
        let policy: TimelineReloadPolicy = useCurrentLocation
            ? .after(.now.addingTimeInterval(refreshInterval))
            : .atEnd
        return Timeline(entries: entries(), policy: policy)
    }
}
