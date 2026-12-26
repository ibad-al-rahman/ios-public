//
//  QiblaView.swift
//  PublicSector
//
//  Created by Hamza Jadid on 20/12/2026.
//

import ComposableArchitecture
import IbadDesign
import SwiftUI

struct QiblaView: View {
    let store: StoreOf<QiblaFeature>

    var body: some View {
        content
            .navigationTitle("qibla")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { store.send(.onAppear) }
            .onDisappear { store.send(.onDisappear) }
    }

    @ViewBuilder
    private var content: some View {
        switch store.authorization {
        case .notDetermined:
            ProgressView()

        case .denied:
            ContentUnavailableView {
                Label("qibla_location_denied_title", systemImage: "location.slash")
            } description: {
                Text("qibla_location_denied_description")
            } actions: {
                Button("open_settings") { store.send(.onTapOpenSettings) }
            }

        case .authorized:
            if let qiblaDirection = store.qiblaDirection {
                compass(qiblaDirection: qiblaDirection)
            } else {
                ProgressView("qibla_locating")
            }
        }
    }

    private func compass(qiblaDirection: Double) -> some View {
        let bearing = Text("qibla_bearing \(Int(qiblaDirection.rounded()))")

        return VStack(spacing: Spacing.extraLarge.rawValue) {
            Spacer()

            QiblaDialView(
                qiblaDirection: qiblaDirection,
                heading: store.heading ?? 0,
                isFacingQibla: store.isFacingQibla
            )
            .frame(maxWidth: 320)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(bearing)

            VStack(spacing: Spacing.standard.rawValue) {
                bearing
                    .font(.text(.headline))
                    .monospacedDigit()

                status
                    .font(.text(.subheadline))
            }
            .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(.large)
        // A light tick every 5° the device turns, like a physical dial's detents.
        .sensoryFeedback(.selection, trigger: store.heading.map { Int(($0 / 5).rounded()) })
        .sensoryFeedback(.success, trigger: store.isFacingQibla) { _, isFacing in isFacing }
    }

    @ViewBuilder
    private var status: some View {
        if store.heading == nil {
            Text("qibla_compass_unavailable")
                .foregroundStyle(.secondary)
        } else if store.isFacingQibla {
            Label("qibla_facing", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        } else if let turnDirection = store.turnDirection {
            turnInstruction(turnDirection)
        }
    }

    private func turnInstruction(_ direction: QiblaFeature.TurnDirection) -> some View {
        let (text, systemImage): (Text, String) = switch direction {
        case let .left(degrees): (Text("qibla_turn_left \(degrees)"), "arrow.counterclockwise")
        case let .right(degrees): (Text("qibla_turn_right \(degrees)"), "arrow.clockwise")
        }
        return Label {
            text.monospacedDigit()
        } icon: {
            Image(systemName: systemImage)
                // Left and right are physical turns and must not mirror in right-to-left layouts.
                .environment(\.layoutDirection, .leftToRight)
        }
        .font(.text(.headline))
        .foregroundStyle(.tint)
        .contentTransition(.numericText())
        .animation(.default, value: direction)
    }
}

/// A compass dial that rotates against the device heading, with the Kaaba marked at the Qibla
/// bearing on its rim. The arrow is fixed to the device, so facing the Qibla means pointing the
/// arrow at the Kaaba.
private struct QiblaDialView: View {
    let qiblaDirection: Double
    let heading: Double
    let isFacingQibla: Bool

    private static let kaabaSize: CGFloat = 28

    private static let cardinals: [(LocalizedStringKey, Double)] = [
        ("compass_north", 0),
        ("compass_east", 90),
        ("compass_south", 180),
        ("compass_west", 270),
    ]

    var body: some View {
        GeometryReader { proxy in
            // Leave room outside the ring for the Kaaba marker.
            let radius = min(proxy.size.width, proxy.size.height) / 2 - Self.kaabaSize - Spacing.small.rawValue

            ZStack {
                dial(radius: radius)
                    .rotationEffect(.degrees(-heading))
                    .animation(.easeOut(duration: 0.2), value: heading)

                Image(systemName: "location.north.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: radius * 0.45)
                    .foregroundStyle(isFacingQibla ? .green : .accentColor)
                    .animation(.easeInOut, value: isFacingQibla)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        // Bearings are physical directions and must not mirror in right-to-left layouts.
        .environment(\.layoutDirection, .leftToRight)
    }

    private func dial(radius: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(.fill.tertiary)

            ForEach(0..<72, id: \.self) { index in
                let isMajor = index.isMultiple(of: 6)
                Capsule()
                    .fill(isMajor ? .primary : .secondary)
                    .frame(width: isMajor ? 2 : 1, height: isMajor ? 12 : 6)
                    .offset(y: -radius + (isMajor ? 6 : 3))
                    .rotationEffect(.degrees(Double(index) * 5))
            }

            ForEach(Self.cardinals, id: \.1) { key, angle in
                Text(key)
                    .font(.text(.headline))
                    .foregroundStyle(angle == 0 ? .red : .primary)
                    .offset(y: -radius + 32)
                    .rotationEffect(.degrees(angle))
            }

            KaabaIcon()
                .frame(width: Self.kaabaSize)
                // Counter the dial's rotation so the Kaaba stays upright on screen.
                .rotationEffect(.degrees(heading - qiblaDirection))
                .offset(y: -radius - Self.kaabaSize / 2 - Spacing.small.rawValue)
                .rotationEffect(.degrees(qiblaDirection))
        }
    }
}

/// A simple drawing of the Kaaba: a dark cube with the gold band of the kiswa and its door.
private struct KaabaIcon: View {
    private static let gold = Color(red: 0.83, green: 0.68, blue: 0.29)

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width
            let shape = RoundedRectangle(cornerRadius: size * 0.1)

            ZStack(alignment: .top) {
                shape
                    .fill(Color(white: 0.12))

                Rectangle()
                    .fill(Self.gold)
                    .frame(height: size * 0.12)
                    .padding(.top, size * 0.22)

                Rectangle()
                    .fill(Self.gold)
                    .frame(width: size * 0.18, height: size * 0.34)
                    .offset(x: size * 0.16, y: size * 0.52)
            }
            .clipShape(shape)
            // Keeps the dark cube visible against a dark background.
            .overlay(shape.strokeBorder(Color.primary.opacity(0.3), lineWidth: 1))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

#Preview {
    NavigationStack {
        QiblaView(store: Store(
            initialState: QiblaFeature.State(
                authorization: .authorized,
                qiblaDirection: 137,
                heading: 90
            ),
            reducer: QiblaFeature.init
        ))
    }
}

#Preview {
    NavigationStack {
        QiblaView(store: Store(
            initialState: QiblaFeature.State(authorization: .denied),
            reducer: QiblaFeature.init
        ))
    }
    .arabicEnvironment()
}
