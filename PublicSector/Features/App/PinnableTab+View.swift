//
//  PinnableTab+View.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import IbadRemoteConfig
import SwiftUI

extension PinnableTab {
    var titleKey: LocalizedStringKey {
        switch self {
        case .adhkar: "adhkar"
        case .settings: "settings"
        case .events: "events"
        case .qibla: "qibla"
        case .fastingLog: "fasting_log"
        }
    }

    var systemImage: String {
        switch self {
        case .adhkar: "book.pages"
        case .settings: "gear"
        case .events: "calendar.badge.clock"
        case .qibla: Self.qiblaSymbol
        case .fastingLog: "moon.stars"
        }
    }

    /// `mecca` ships with iOS 18; earlier versions fall back to a compass direction.
    private static var qiblaSymbol: String {
        if #available(iOS 18, *) {
            return "mecca"
        }
        return "location.north.circle"
    }
}

extension View {
    /// Hides the view when the tab's feature flag is off.
    @ViewBuilder
    func featureFlagged(_ tab: PinnableTab) -> some View {
        if let flag = tab.featureFlag {
            featureFlagged(flag)
        } else {
            self
        }
    }
}
