//
//  Emblem.swift
//  Space Travel
//

import SwiftUI

/// The astronaut's porthole over the wordmark.
/// LaunchScreen.storyboard lays out the same two images with the same numbers, so the
/// launch screen hands over to the app without a jump. Change both together.
struct Emblem: View {
    let diameter: CGFloat

    static let spacing: CGFloat = 28
    static let wordmarkShare: CGFloat = 0.83

    static func diameter(fitting size: CGSize) -> CGFloat {
        min(size.width * 0.62, size.height * 0.4, 320)
    }

    var body: some View {
        VStack(spacing: Self.spacing) {
            Image(.porthole)
                .resizable()
                .frame(width: diameter, height: diameter)
            Image(.wordmark)
                .resizable()
                .scaledToFit()
                .frame(width: diameter * Self.wordmarkShare)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Space Travel")
    }
}

/// The logo's comet, running laps around the porthole rim while the game loads.
struct RimComet: View {
    let diameter: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let laps = timeline.date.timeIntervalSince(start) / 2.6
            comet
                .rotationEffect(.degrees(reduceMotion ? -45 : laps * 360 - 90))
                .opacity(reduceMotion ? 1 : min(max(laps * 5, 0), 1))
        }
        // Room for the glow, which spills over the rim.
        .padding(-diameter * 0.1)
        .accessibilityHidden(true)
    }

    private var comet: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            // The middle of the rim, whose width is a fixed share of the porthole.
            let orbit = diameter / 2 * 0.955
            let head = diameter * 0.021
            let sweep = 130.0

            func point(_ degrees: Double, _ radius: CGFloat) -> CGPoint {
                let angle = degrees * .pi / 180
                return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            }

            let steps = Array(stride(from: -sweep, through: 0, by: 2))
            let outer = steps.map { point($0, orbit + head * (1 + $0 / sweep)) }
            let inner = steps.map { point($0, orbit - head * (1 + $0 / sweep)) }
            context.fill(Path(closed: outer + inner.reversed()), with: .conicGradient(
                Gradient(stops: [
                    .init(color: Palette.comet.opacity(0), location: 0),
                    .init(color: Palette.comet, location: sweep / 360),
                    .init(color: Palette.comet, location: 1)
                ]),
                center: center,
                angle: .degrees(-sweep)
            ))

            let tip = point(0, orbit)
            context.drawGlow(Palette.comet, at: tip, from: 0, to: head * 4.5, strength: 0.85)
            context.fill(Path(ellipseIn: CGRect(center: tip, radius: head * 1.25)), with: .color(Palette.ice))
        }
    }
}
