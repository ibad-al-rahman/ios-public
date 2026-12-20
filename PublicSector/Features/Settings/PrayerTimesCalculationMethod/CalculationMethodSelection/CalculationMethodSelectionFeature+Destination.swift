//
//  CalculationMethodSelectionFeature+Destination.swift
//  PublicSector
//
//  Created by Hamza Jadid on 23/07/2026.
//

import ComposableArchitecture

extension CalculationMethodSelectionFeature {
    @Reducer
    struct Destination {
        @ObservableState
        enum State: Equatable {
            case locationSearch(LocationSearchFeature.State)
            case alert(AlertState<Action.Alert>)
        }

        enum Action {
            case locationSearch(LocationSearchFeature.Action)
            case alert(Alert)

            enum Alert {
                case openSettings
                case cancel
            }
        }

        var body: some ReducerOf<Self> {
            Scope(state: \.locationSearch, action: \.locationSearch) {
                LocationSearchFeature()
            }
        }
    }
}

extension AlertState where Action == CalculationMethodSelectionFeature.Destination.Action.Alert {
    static var locationAccessDenied: Self {
        AlertState {
            TextState("location_access_denied")
        } actions: {
            ButtonState(role: .cancel, action: .cancel) {
                TextState("cancel")
            }
            ButtonState(action: .openSettings) {
                TextState("open_settings")
            }
        } message: {
            TextState("enable_location_prayer_times_alert")
        }
    }

    static var currentLocationUnavailable: Self {
        AlertState {
            TextState("current_location_unavailable")
        } actions: {
            ButtonState(role: .cancel, action: .cancel) {
                TextState("ok")
            }
        } message: {
            TextState("current_location_unavailable_message")
        }
    }
}
