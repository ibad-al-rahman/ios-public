//
//  PinnableTab.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import IbadRemoteConfig

/// A screen the user can pin to the tab bar, between the fixed Prayer Times and Tools tabs.
/// Screens that aren't pinned are listed in Tools instead.
enum PinnableTab: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case adhkar
    case settings
    case events
    case qibla
    case fastingLog

    /// iPhone shows at most 5 tabs before adding its own More tab, and Prayer Times and Tools
    /// take 2 of them.
    static let maxPinned = 3
    static let defaultPinned: [PinnableTab] = [.adhkar, .settings]

    var id: Self { self }

    /// `nil` when the screen has no feature flag.
    var featureFlag: FeatureFlagKey? {
        switch self {
        case .adhkar: .adhkarScreen
        case .settings: nil
        case .events: .eventsScreen
        case .qibla: .qiblaScreen
        case .fastingLog: .fastingLogScreen
        }
    }
}
