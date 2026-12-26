// The Swift Programming Language
// https://docs.swift.org/swift-book

import Combine
import Miqat
import Dependencies
import DependenciesMacros
import Foundation
import Sharing

@DependencyClient
public struct MiqatService: Sendable {
    public var getMiqatData: @Sendable (
        _ timestampSecs: TimeInterval
    ) -> MiqatData = { MiqatData(timestampSecs: $0, method: .default) }

    /// Computes prayer times for an explicit method without reading or writing shared storage.
    /// Used for previewing an in-flight configuration in settings.
    public var previewMiqatData: @Sendable (
        _ timestampSecs: TimeInterval,
        _ method: MiqatPrayerTimesCalculationMethod
    ) -> MiqatData = { MiqatData(timestampSecs: $0, method: $1) }

    public var getIslamicEvents: @Sendable (_ year: Int) -> [MiqatEventOccurrence] = { _ in [] }

    /// Every event from the date of `timestampSecs` through `withinDays` days later, both ends
    /// included, sorted chronologically.
    public var getUpcomingEvents: @Sendable (
        _ timestampSecs: TimeInterval,
        _ withinDays: Int
    ) -> [MiqatEventOccurrence] = { _, _ in [] }

    /// The ruling on fasting the date of `timestampSecs`.
    public var getFastingStatus: @Sendable (_ timestampSecs: TimeInterval) -> FastingStatus = { _ in .permissible }

    /// Every day from the date of `timestampSecs` through `withinDays` days later, both ends
    /// included, whose ruling isn't permissible, in date order.
    public var getFastingSchedule: @Sendable (
        _ timestampSecs: TimeInterval,
        _ withinDays: Int
    ) -> [MiqatFastingDay] = { _, _ in [] }

    /// The Ramadan in progress at the given time, or the most recent one before it.
    public var getLatestRamadan: @Sendable (
        _ timestampSecs: TimeInterval
    ) -> MiqatRamadan = { _ in MiqatRamadan(hijriYear: 0, dayCount: 30, currentDay: nil) }

    /// Direction of the Qibla from the given coordinates, in degrees clockwise from true north.
    public var qiblaDirection: @Sendable (_ latitude: Double, _ longitude: Double) -> Double = { _, _ in 0 }

    /// Persists the calculation method to the shared App Group container. Subsequent
    /// `getMiqatData` calls (in both the app and the widget) use the new method.
    ///
    /// When the method is astronomical, its config is also retained separately so it can be restored
    /// after the user toggles to precomputed and back (see `getRetainedAstronomicalConfig`).
    public var setCalculationMethod: @Sendable (_ method: MiqatPrayerTimesCalculationMethod) -> Void

    /// The currently persisted calculation method.
    public var getCalculationMethod: @Sendable () -> MiqatPrayerTimesCalculationMethod = { .default }

    /// The last astronomical configuration the user set, retained across toggles to precomputed.
    /// `nil` if the user has never configured an astronomical method.
    public var getRetainedAstronomicalConfig: @Sendable () -> AstronomicalConfig? = { nil }

    /// Moves the persisted astronomical coordinates (active and retained config) to `coordinates`.
    /// Returns `false`, leaving storage untouched, when the method is precomputed or the move is too
    /// small to matter (see `Miqat.Coordinates.relocationThresholdMeters`).
    public var relocate: @Sendable (_ coordinates: Miqat.Coordinates) -> Bool = { _ in false }

    /// Emits whenever the persisted calculation method changes, including changes written by the
    /// widget or by a background location sync, so open screens can recompute.
    public var calculationMethodChanges: @Sendable () -> AsyncStream<Void> = { .finished }
}

extension MiqatService: DependencyKey {
    public static var liveValue: MiqatService {
        return MiqatService(
            getMiqatData: { timestampSecs in
                @Shared(.calculationMethod) var method
                return MiqatData(timestampSecs: timestampSecs, method: method)
            },
            previewMiqatData: { timestampSecs, method in
                MiqatData(timestampSecs: timestampSecs, method: method)
            },
            getIslamicEvents: { year in
                Miqat.eventsForGregorianYear(gregorianYear: Int32(year)).map(MiqatEventOccurrence.init)
            },
            getUpcomingEvents: { timestampSecs, withinDays in
                Miqat.upcomingEvents(
                    fromTimestampSecs: Int64(timestampSecs),
                    withinDays: UInt32(clamping: withinDays)
                ).map(MiqatEventOccurrence.init)
            },
            getFastingStatus: { timestampSecs in
                // `nil` only for timestamps far outside any real date.
                Miqat.fastingStatus(timestampSecs: Int64(timestampSecs)) ?? .permissible
            },
            getFastingSchedule: { timestampSecs, withinDays in
                Miqat.fastingSchedule(
                    fromTimestampSecs: Int64(timestampSecs),
                    withinDays: UInt32(clamping: withinDays)
                ).map(MiqatFastingDay.init)
            },
            getLatestRamadan: { timestampSecs in
                MiqatRamadan.latest(asOf: timestampSecs)
            },
            qiblaDirection: { latitude, longitude in
                Miqat.qiblahDirection(coordinates: Coordinates(
                    latitude: latitude,
                    longitude: longitude,
                    elevation: 0
                ))
            },
            setCalculationMethod: { method in
                @Shared(.calculationMethod) var stored
                $stored.withLock { $0 = method }
                // Retain the astronomical config so it survives a switch to precomputed.
                if let config = method.asAstronomical {
                    @Shared(.retainedAstronomicalConfig) var retained
                    $retained.withLock { $0 = config }
                }
            },
            getCalculationMethod: {
                @Shared(.calculationMethod) var method
                return method
            },
            getRetainedAstronomicalConfig: {
                @Shared(.retainedAstronomicalConfig) var config
                return config
            },
            relocate: { coordinates in
                @Shared(.calculationMethod) var method
                @Shared(.retainedAstronomicalConfig) var retained
                // Change only the coordinates, inside the lock, so a concurrent edit to the method,
                // madhab or offsets isn't overwritten with a stale copy.
                let moved = $method.withLock { method in
                    guard var config = method.asAstronomical,
                          config.coordinates.distance(to: coordinates) >= Miqat.Coordinates.relocationThresholdMeters
                    else { return false }
                    config.coordinates = coordinates
                    method = .astronomical(config)
                    return true
                }
                guard moved else { return false }
                $retained.withLock { $0?.coordinates = coordinates }
                return true
            },
            calculationMethodChanges: {
                AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
                    @SharedReader(.calculationMethod) var method
                    let cancellable = UncheckedSendable(
                        $method.publisher.dropFirst().sink { _ in continuation.yield() }
                    )
                    continuation.onTermination = { _ in cancellable.value.cancel() }
                }
            }
        )
    }
}

extension MiqatService: TestDependencyKey {
    public static var previewValue: MiqatService {
        MiqatService()
    }

    public static var testValue: MiqatService {
        MiqatService()
    }
}

public extension DependencyValues {
    var miqatService: MiqatService {
        get { self[MiqatService.self] }
        set { self[MiqatService.self] = newValue }
    }
}
