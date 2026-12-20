//
//  QiblaFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import Foundation
import IbadAnalytics
import MiqatKit

@Reducer
struct QiblaFeature {
    @Dependency(\.compass) private var compass
    @Dependency(\.miqatService) private var miqatService
    @Dependency(\.externalDeepLinks) private var externalDeepLinks

    @ObservableState
    struct State: Equatable {
        /// How close, in degrees, the device must point to the Qibla to count as facing it.
        static let alignmentTolerance = 5.0

        var authorization: LocationAuthorization = .notDetermined
        /// Degrees clockwise from true north; `nil` until the first location fix.
        var qiblaDirection: Double?
        /// Device heading, unwrapped so it changes continuously across north (359° → 361°) and the
        /// dial never animates the long way round. `nil` until the compass reports.
        var heading: Double?

        var isFacingQibla: Bool {
            guard let offset = qiblaOffset else { return false }
            return abs(offset) <= Self.alignmentTolerance
        }

        /// Which way to turn, and by how much, to face the Qibla along the shortest arc.
        /// `nil` when already facing it or while the direction or heading is unknown.
        var turnDirection: TurnDirection? {
            guard let offset = qiblaOffset, abs(offset) > Self.alignmentTolerance else { return nil }
            let degrees = Int(abs(offset).rounded())
            return offset > 0 ? .right(degrees: degrees) : .left(degrees: degrees)
        }

        /// Signed angle from the heading to the Qibla in (-180°, 180°]; positive is clockwise.
        private var qiblaOffset: Double? {
            guard let qiblaDirection, let heading else { return nil }
            return (qiblaDirection - heading).remainder(dividingBy: 360)
        }
    }

    enum TurnDirection: Equatable {
        case left(degrees: Int)
        case right(degrees: Int)
    }

    enum Action: BaseAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case delegate(DelegateAction)
        case dependent(DependentAction)

        enum ViewAction {
            case onAppear
            case onDisappear
            case onTapOpenSettings
        }

        @CasePathable
        enum ReducerAction {
            case compass(CompassEvent)
        }

        @CasePathable
        enum DelegateAction { }

        @CasePathable
        enum DependentAction { }
    }

    private enum CancelID {
        case compass
    }

    var body: some ReducerOf<Self> {
        AnalyticsReducer { _, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "Qibla")

            default:
                return .none
            }
        }
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                return .run { send in
                    for await event in compass.events() {
                        await send(.reducer(.compass(event)))
                    }
                }
                .cancellable(id: CancelID.compass, cancelInFlight: true)

            case .view(.onDisappear):
                return .cancel(id: CancelID.compass)

            case .view(.onTapOpenSettings):
                return .run { _ in await externalDeepLinks.appSettings() }

            case let .reducer(.compass(.authorization(authorization))):
                state.authorization = authorization
                guard authorization == .notDetermined else { return .none }
                return .run { _ in await compass.requestAuthorization() }

            case let .reducer(.compass(.location(latitude, longitude))):
                state.qiblaDirection = miqatService.qiblaDirection(latitude, longitude)
                return .none

            case let .reducer(.compass(.heading(heading))):
                if let current = state.heading {
                    state.heading = current + (heading - current).remainder(dividingBy: 360)
                } else {
                    state.heading = heading
                }
                return .none

            default:
                return .none
            }
        }
    }
}
