//
//  AppFeature.swift
//  PublicSector
//
//  Created by Hamza Jadid on 24/08/2024.
//

import ComposableArchitecture
import IbadAnalytics
import MiqatKit

@Reducer
struct AppFeature {
    @Dependency(\.prayerTimesNotificationScheduler.scheduleNotifications) private var scheduleNotifications
    @Dependency(\.adhkarNotificationScheduler.scheduleNotifications) private var scheduleAdhkarNotifications
    @Dependency(\.widgetReloader.reloadAll) private var reloadWidgets
    @Dependency(\.miqatService) private var miqatService
    @Dependency(\.currentLocation) private var currentLocation

    enum Tab: Hashable {
        case prayerTimes
        case pinned(PinnableTab)
        case tools
    }

    @ObservableState
    struct State: Equatable {
        @SharedReader(.appearance) var appearance = .system
        @SharedReader(.pinnedTabs) var pinnedTabs

        var selectedTab: Tab = .prayerTimes
        var prayerTimes = PrayerTimesFeature.State()
        var tools = ToolsFeature.State()
        var settings = SettingsFeature.State()
        var adhkar = AdhkarFeature.State()
        var events = EventsFeature.State()
        var qibla = QiblaFeature.State()
        var fastingLog = FastingLogFeature.State()
    }

    enum Action: BaseAction, BindableAction {
        case view(ViewAction)
        case reducer(ReducerAction)
        case dependent(DependentAction)
        case delegate(DelegateAction)
        case binding(BindingAction<State>)

        enum ViewAction {
            case onAppear
            case sceneDidBecomeActive
        }
        @CasePathable
        enum ReducerAction {
            case deepLink(RootRoute)
        }
        @CasePathable
        enum DelegateAction { }

        @CasePathable
        enum DependentAction {
            case prayerTimes(PrayerTimesFeature.Action)
            case tools(ToolsFeature.Action)
            case settings(SettingsFeature.Action)
            case adhkar(AdhkarFeature.Action)
            case events(EventsFeature.Action)
            case qibla(QiblaFeature.Action)
            case fastingLog(FastingLogFeature.Action)
        }
    }

    var body: some ReducerOf<Self> {
        AnalyticsReducer { state, action in
            switch action {
            case .view(.onAppear):
                return .screen(name: "App")

            default:
                return .none
            }
        }
        BindingReducer()
        Reduce { state, action in
            switch action {
            case .view(.onAppear):
                reloadWidgets()
                return .merge(
                    .run { _ in
                        await scheduleNotifications()
                        await scheduleAdhkarNotifications()
                    },
                    syncCurrentLocation()
                )

            case .view(.sceneDidBecomeActive):
                return syncCurrentLocation()

            case let .reducer(.deepLink(.adhkar(.collection(collection)))):
                let tour = AdhkarFeature.Destination.State.tour(AdhkarTourFeature.State(collection: collection))
                if state.pinnedTabs.contains(.adhkar) {
                    state.selectedTab = .pinned(.adhkar)
                    state.adhkar.destination = tour
                } else {
                    var adhkar = AdhkarFeature.State()
                    adhkar.destination = tour
                    state.selectedTab = .tools
                    state.tools.destination = .adhkar(adhkar)
                }
                return .none

            case .reducer(.deepLink(.prayerTimes)):
                state.selectedTab = .prayerTimes
                return .none

            default:
                return .none
            }
        }
        Scope(state: \.prayerTimes, action: \.dependent.prayerTimes) {
            PrayerTimesFeature()
        }
        Scope(state: \.tools, action: \.dependent.tools) {
            ToolsFeature()
        }
        Scope(state: \.settings, action: \.dependent.settings) {
            SettingsFeature()
        }
        Scope(state: \.adhkar, action: \.dependent.adhkar) {
            AdhkarFeature()
        }
        Scope(state: \.events, action: \.dependent.events) {
            EventsFeature()
        }
        Scope(state: \.qibla, action: \.dependent.qibla) {
            QiblaFeature()
        }
        Scope(state: \.fastingLog, action: \.dependent.fastingLog) {
            FastingLogFeature()
        }
    }

    /// Follows the device location when the user opted in, so prayer times, notifications and
    /// widgets stay correct for travellers without revisiting settings.
    ///
    /// Not cancellable: overlapping syncs (launch fires both `onAppear` and `sceneDidBecomeActive`)
    /// share one location request, and cancelling one after it relocated would skip its reschedule.
    private func syncCurrentLocation() -> Effect<Action> {
        .run { _ in
            @Shared(.useCurrentLocation) var useCurrentLocation
            guard useCurrentLocation else { return }
            let moved = await miqatService.syncWithCurrentLocation(using: currentLocation)
            // Reschedule even without a move here: a widget may have already relocated the
            // coordinates, and notifications can only be scheduled from the app.
            await scheduleNotifications()
            if moved { reloadWidgets() }
        }
    }
}
