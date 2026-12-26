//
//  SharedState+Keys.swift
//  PublicSector
//
//  Created by Hamza Jadid on 29/09/2024.
//

import Sharing

extension SharedKey where Self == AppStorageKey<Settings.Appearance> {
    static var appearance: Self {
        appStorage("appearance")
    }
}

extension SharedKey where Self == AppStorageKey<Bool> {
    static var notificationsEnabled: Self {
        appStorage("notificationsEnabled")
    }
}

extension SharedKey where Self == AppStorageKey<Bool?> {
    /// `nil` until the first launch decides whether onboarding is needed: installs that already
    /// carry user settings are marked `true` without showing it. `false` means it still has to run.
    static var hasCompletedOnboarding: Self {
        appStorage("hasCompletedOnboarding")
    }
}

extension SharedKey where Self == FileStorageKey<Settings.PrayerTimesNotifications> {
    static var prayerTimesNotifications: Self {
        fileStorage(.documentsDirectory.appending(path: "prayerTimesNotifications.json"))
    }
}

extension SharedKey where Self == FileStorageKey<Settings.AdhkarNotifications> {
    static var adhkarNotifications: Self {
        fileStorage(.documentsDirectory.appending(path: "adhkarNotifications.json"))
    }
}

extension SharedKey where Self == FileStorageKey<FastingLog>.Default {
    static var fastingLog: Self {
        Self[.fileStorage(.documentsDirectory.appending(path: "fastingLog.json")), default: FastingLog()]
    }
}

extension SharedKey where Self == FileStorageKey<Settings.SelectedLocation?> {
    // Stored in the shared App Group container (not `.documentsDirectory`) so the widget can
    // read the same location and compute identical astronomical prayer times as the app.
    static var selectedLocation: Self {
        fileStorage(.documentsDirectory.appending(path: "selectedLocation.json"))
    }
}

extension SharedKey where Self == FileStorageKey<[PinnableTab]>.Default {
    static var pinnedTabs: Self {
        Self[
            .fileStorage(.documentsDirectory.appending(path: "pinnedTabs.json")),
            default: PinnableTab.defaultPinned
        ]
    }
}
