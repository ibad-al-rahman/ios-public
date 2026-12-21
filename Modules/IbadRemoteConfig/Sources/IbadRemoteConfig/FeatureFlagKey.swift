//
//  FeatureFlagKey.swift
//  IbadRemoteConfig
//
//  Created by Hamza Jadid on 20/12/2024.
//

public enum FeatureFlagKey: String, Codable, CaseIterable, Sendable {
    case forceUpdate = "ff_mobile_forceUpdate"
    case adhkarScreen = "ff_apple_adhkar_screen"
    case eventsScreen = "ff_apple_events_screen"
    case qiblaScreen = "ff_apple_qibla_screen"
    case fastingLogScreen = "ff_apple_fasting_log_screen"
    case prayerTimesNotifications = "ff_apple_prayerTimes_notifications"
    case adhkarNotifications = "ff_apple_adhkar_notifications"
    case prayerTimesCalculationMethod = "ff_apple_settings_prayerTimesCalcuationMethod"

    public var display: String {
        switch self {
        case .forceUpdate: "Force update"
        case .adhkarScreen: "Adhkar screen"
        case .eventsScreen: "Events screen"
        case .qiblaScreen: "Qibla screen"
        case .fastingLogScreen: "Fasting log screen"
        case .prayerTimesNotifications: "Prayer time notifications"
        case .adhkarNotifications: "Adhkar notifications"
        case .prayerTimesCalculationMethod: "Prayer time calculation method"
        }
    }

    public var description: String {
        switch self {
        case .forceUpdate: "Enable force update screen"
        case .adhkarScreen: "Enable adhkar screen"
        case .eventsScreen: "Enable events screen"
        case .qiblaScreen: "Enable qibla screen"
        case .fastingLogScreen: "Enable fasting log screen"
        case .prayerTimesNotifications: "Enable prayer times notifications"
        case .adhkarNotifications: "Enable morning and evening adhkar notifications"
        case .prayerTimesCalculationMethod: "Enable the ability to configure prayer times calculation method"
        }
    }
}
