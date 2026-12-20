//
//  CompassClient.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import CoreLocation
import Dependencies
import DependenciesMacros

enum LocationAuthorization: Equatable, Sendable {
    case notDetermined
    case denied
    case authorized
}

enum CompassEvent: Equatable, Sendable {
    case authorization(LocationAuthorization)
    case location(latitude: Double, longitude: Double)
    /// Degrees clockwise from true north (magnetic north when true north is unavailable).
    case heading(Double)
}

@DependencyClient
struct CompassClient: Sendable {
    /// Streams authorization changes, location fixes and heading updates. The current
    /// authorization is emitted first; updates start once access is granted and stop when the
    /// stream is cancelled.
    var events: @Sendable () -> AsyncStream<CompassEvent> = { .finished }
    var requestAuthorization: @Sendable () async -> Void
}

extension CompassClient: DependencyKey {
    static let liveValue = CompassClient(
        events: {
            AsyncStream { continuation in
                Task { @MainActor in
                    CompassManager.shared.subscribe(continuation)
                }
            }
        },
        requestAuthorization: { @MainActor in
            CompassManager.shared.requestAuthorization()
        }
    )

    static let testValue = CompassClient()
}

extension DependencyValues {
    var compass: CompassClient {
        get { self[CompassClient.self] }
        set { self[CompassClient.self] = newValue }
    }
}

/// Owns the `CLLocationManager`, which must live on the main thread to receive delegate callbacks.
@MainActor
private final class CompassManager: NSObject, @preconcurrency CLLocationManagerDelegate {
    static let shared = CompassManager()

    private let manager = CLLocationManager()
    private var continuation: AsyncStream<CompassEvent>.Continuation?
    private var subscriptionID = UUID()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.distanceFilter = 1_000
        manager.headingFilter = 1
    }

    func subscribe(_ continuation: AsyncStream<CompassEvent>.Continuation) {
        self.continuation?.finish()
        let id = UUID()
        subscriptionID = id
        self.continuation = continuation
        continuation.onTermination = { _ in
            Task { @MainActor in CompassManager.shared.stop(id) }
        }
        continuation.yield(.authorization(authorization))
        startIfAuthorized()
    }

    func requestAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        continuation?.yield(.authorization(authorization))
        startIfAuthorized()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        continuation?.yield(.location(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        let heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
        continuation?.yield(.heading(heading))
    }

    private var authorization: LocationAuthorization {
        switch manager.authorizationStatus {
        case .notDetermined: .notDetermined
        case .authorizedAlways, .authorizedWhenInUse: .authorized
        case .denied, .restricted: .denied
        @unknown default: .denied
        }
    }

    private func startIfAuthorized() {
        guard continuation != nil, authorization == .authorized else { return }
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    /// Stops updates unless a newer subscription has replaced the one that ended.
    private func stop(_ id: UUID) {
        guard id == subscriptionID else { return }
        continuation = nil
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }
}
