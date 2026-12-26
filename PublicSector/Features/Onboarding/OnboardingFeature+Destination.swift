//
//  OnboardingFeature+Destination.swift
//  PublicSector
//
//  Created by Hamza Jadid on 26/12/2026.
//

import ComposableArchitecture

extension OnboardingFeature {
    @Reducer
    struct Destination {
        @ObservableState
        enum State: Equatable {
            case calculationMethodSelection(CalculationMethodSelectionFeature.State)
            case alert(AlertState<NotificationsFeature.Destination.Action.Alert>)
        }

        enum Action {
            case calculationMethodSelection(CalculationMethodSelectionFeature.Action)
            case alert(NotificationsFeature.Destination.Action.Alert)
        }

        var body: some ReducerOf<Self> {
            Scope(state: \.calculationMethodSelection, action: \.calculationMethodSelection) {
                CalculationMethodSelectionFeature()
            }
        }
    }
}
