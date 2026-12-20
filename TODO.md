# TODO

## Next up

### Daily prayer times: "Show more"
- [ ] Add a "Show more / Show less" toggle at the bottom of the timings section in `DailyPrayerTimesView`
- [ ] Remember the toggle state across launches (`@Shared(.appStorage)` key in `SharedState+Keys.swift`)
- [ ] Extra times to show when expanded:
  - [ ] Imsak (fajr − 20 min) outside Ramadan, since Ramadan already shows it in the main list
  - [ ] Midnight: maghrib + ½ × (next day's fajr − maghrib)
  - [ ] Last third of the night: maghrib + ⅔ × (next day's fajr − maghrib)
- [ ] Keep `MiqatData.imsak` Ramadan-only: the weekly views use `imsak != nil` to decide whether to show the imsak column
- [ ] Share the 20-min imsak offset between `MiqatData` and the new code instead of duplicating it
- [ ] Add `midnight` and `last_third_of_night` cases to `Prayer`, plus `show_more` and `show_less` strings (ar + en)
- [ ] Unit tests for the extra-times calculation

### Alarms & timers permission (AlarmKit)
- [ ] Add `NSAlarmKitUsageDescription` to `PublicSector/Resources/Info.plist`, localized in `InfoPlist.xcstrings`
- [ ] Extend the `Permissions` client with `getAlarmPermissionStatus` and `requestAlarmPermission` (`AlarmManager.shared`)
- [ ] Guard with `#available(iOS 26, *)`; the deployment target is iOS 17.x
- [ ] Decide where the permission is requested (e.g. Notifications settings, "azan as alarm" toggle)
- [ ] Tests for the permission flow (mirror `NotificationsFeatureTests`)

### Hijri calculation method
- [ ] **Miqat (Rust lib):** expose a Hijri method enum (e.g. Umm al-Qura, tabular/civil, astronomical) through the UniFFI bindings
  - [ ] Accept it in `HijriDateInfo.fromTimestamp` and `eventsForGregorianYear` (both take no method today)
  - [ ] Optionally support a manual ±1/±2 day adjustment for local moon-sighting announcements
  - [ ] Release and bump `miqat` in `Modules/MiqatKit/Package.swift` (currently `from: "0.6.1"`)
- [ ] **MiqatKit:** persist the selected Hijri method in the App Group, like `MiqatPrayerTimesCalculationMethod`, so the widgets match
- [ ] Pass the method through `MiqatData` (Hijri date, events, Ramadan imsak/Eid detection) and `getIslamicEvents`
- [ ] Settings screen to pick the method (and adjustment), with a live preview of today's Hijri date
- [ ] Reload widget timelines and reschedule notifications when it changes
- [ ] Tests for persistence and for date/event changes per method

## Backlog

### Prayer times
- [ ] Automatic location (CoreLocation) for astronomical mode
  - [ ] Suggest the nearest Dar El Fatwa preset when in a supported city
  - [ ] Background significant-location-change so widget and notifications follow travel
- [ ] Better daily view: next-prayer countdown, current-prayer highlight, sun progress arc
- [ ] Elevation support (check `Miqat` support first; only affects sunrise/maghrib)
- [ ] Qibla compass
- [ ] Ramadan mode: suhoor/iftar emphasis, fasting countdown

### Notifications
- [ ] Per-prayer azan sound (incl. separate Fajr azan / silent / default)
- [ ] "X minutes before" pre-prayer reminders

### Widgets & system integration
- [ ] Live Activity / Dynamic Island for the next prayer
- [ ] More lock-screen widget families (`.accessoryCircular`, `.accessoryInline`)
- [ ] Control Center control / interactive widget (mute today's azan, open adhkar)
- [ ] More App Intents: next prayer, today's Hijri date; Focus filter

### Apple Watch
- [ ] watchOS target computing times locally from `AstronomicalConfig` synced via WatchConnectivity (App Group isn't shared with the watch)
- [ ] Complications reusing `PrayerTimesWidgetView`
- [ ] Tasbih counter with haptics

### Adhkar & content
- [ ] More collections: after-prayer, sleep, waking, travel, eating
- [ ] Standalone tasbih counter
- [ ] Hijri ↔ Gregorian converter in Events
- [ ] Export Hijri events to Calendar / ICS feed

### Engagement & platform
- [ ] On-device prayer log / streaks (optional HealthKit mindful minutes)
- [ ] iPad / Mac layouts (weekly view)
- [ ] Onboarding: location, calculation method, notification permission in one flow

### App Store
- [ ] Automated screenshots via UI tests + fastlane `snapshot`/`frameit` (ar/en, light/dark)
