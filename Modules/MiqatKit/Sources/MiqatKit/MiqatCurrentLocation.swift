//
//  MiqatCurrentLocation.swift
//  MiqatKit
//
//  Created by Hamza Jadid on 20/12/2026.
//

import CoreLocation
import Dependencies
import DependenciesMacros
import Foundation
import Miqat
import Sharing

public enum LocationAuthorization: Equatable, Sendable {
    case notDetermined
    case denied
    case authorized

    public init(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .authorizedAlways, .authorizedWhenInUse: self = .authorized
        case .denied, .restricted: self = .denied
        @unknown default: self = .denied
        }
    }
}

public enum CurrentLocationError: Error, Equatable {
    case unauthorized
    case timedOut
}

/// One-shot access to the device location, used to keep astronomical prayer times following the
/// user when they opt into "use current location". Lives in MiqatKit so the app and the widget
/// extension share it.
@DependencyClient
public struct CurrentLocationClient: Sendable {
    /// The current location access, prompting for when-in-use access first if it hasn't been decided.
    public var requestAuthorization: @Sendable () async -> LocationAuthorization = { .notDetermined }
    /// A single location fix. Throws when access is not granted or no fix arrives in time.
    public var currentCoordinates: @Sendable () async throws -> Miqat.Coordinates
    /// The locality name for the coordinates (e.g. "Istanbul"), or `nil` if it can't be resolved.
    public var placeName: @Sendable (_ coordinates: Miqat.Coordinates) async -> String? = { _ in nil }
}

extension CurrentLocationClient: DependencyKey {
    public static let liveValue = CurrentLocationClient(
        requestAuthorization: { @MainActor in
            await LocationFetcher.shared.requestAuthorization()
        },
        currentCoordinates: { @MainActor in
            let coordinate = try await LocationFetcher.shared.requestLocation().coordinate
            return Miqat.Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude, elevation: 0)
        },
        placeName: { coordinates in
            let location = CLLocation(latitude: coordinates.latitude, longitude: coordinates.longitude)
            let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first
            return placemark?.locality ?? placemark?.administrativeArea ?? placemark?.country
        }
    )

    public static let testValue = CurrentLocationClient()
}

public extension DependencyValues {
    var currentLocation: CurrentLocationClient {
        get { self[CurrentLocationClient.self] }
        set { self[CurrentLocationClient.self] = newValue }
    }
}

public extension MiqatService {
    /// Moves the astronomical coordinates to the device location when the user opted into
    /// "use current location". Returns `true` when the persisted method changed, so callers can
    /// reschedule notifications and reload widgets.
    func syncWithCurrentLocation(using location: CurrentLocationClient) async -> Bool {
        @Shared(.useCurrentLocation) var useCurrentLocation
        guard useCurrentLocation,
              getCalculationMethod().asAstronomical != nil,
              let coordinates = try? await location.currentCoordinates()
        else { return false }
        return relocate(coordinates)
    }
}

extension Miqat.Coordinates {
    /// Movement below this distance is ignored: prayer times shift by well under a minute, and
    /// skipping it avoids rescheduling notifications and reloading widgets on every small move.
    static let relocationThresholdMeters: CLLocationDistance = 5_000

    func distance(to other: Miqat.Coordinates) -> CLLocationDistance {
        CLLocation(latitude: latitude, longitude: longitude)
            .distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}

/// Owns the `CLLocationManager`, which must be created on the main thread to receive delegate
/// callbacks (in the app and in the widget extension alike).
@MainActor
private final class LocationFetcher: NSObject, @preconcurrency CLLocationManagerDelegate {
    static let shared = LocationFetcher()

    /// A fix this recent is reused instead of waking the GPS again.
    private static let maximumCachedAge: TimeInterval = 10 * 60
    private static let timeout: Duration = .seconds(15)

    private let manager = CLLocationManager()
    private var authorizationContinuations: [CheckedContinuation<LocationAuthorization, Never>] = []
    private var locationContinuations: [CheckedContinuation<CLLocation, any Error>] = []
    private var timeoutTask: Task<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var authorization: LocationAuthorization {
        LocationAuthorization(manager.authorizationStatus)
    }

    func requestAuthorization() async -> LocationAuthorization {
        guard authorization == .notDetermined else { return authorization }
        return await withCheckedContinuation { continuation in
            authorizationContinuations.append(continuation)
            manager.requestWhenInUseAuthorization()
        }
    }

    func requestLocation() async throws -> CLLocation {
        guard authorization == .authorized else { throw CurrentLocationError.unauthorized }
        if let cached = manager.location, -cached.timestamp.timeIntervalSinceNow < Self.maximumCachedAge {
            return cached
        }
        return try await withCheckedThrowingContinuation { continuation in
            locationContinuations.append(continuation)
            // Concurrent callers (e.g. both widgets) share the in-flight request.
            guard locationContinuations.count == 1 else { return }
            manager.requestLocation()
            timeoutTask = Task { [weak self] in
                try? await Task.sleep(for: Self.timeout)
                guard !Task.isCancelled else { return }
                self?.finishLocationRequest(.failure(CurrentLocationError.timedOut))
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard authorization != .notDetermined else { return }
        let continuations = authorizationContinuations
        authorizationContinuations = []
        continuations.forEach { $0.resume(returning: authorization) }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        finishLocationRequest(.success(location))
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        finishLocationRequest(.failure(error))
    }

    private func finishLocationRequest(_ result: Result<CLLocation, any Error>) {
        timeoutTask?.cancel()
        timeoutTask = nil
        let continuations = locationContinuations
        locationContinuations = []
        continuations.forEach { $0.resume(with: result) }
    }
}
