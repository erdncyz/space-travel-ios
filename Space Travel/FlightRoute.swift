//
//  FlightRoute.swift
//  Space Travel
//
//  The aim of the game in one picture: leave home, collect the stars,
//  slip between the moon and the aliens, reach the next world.
//

import SwiftUI

struct FlightRoute: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var departure: Date?

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || departure == nil)) { timeline in
            Canvas { context, size in
                let flight: Flight
                if reduceMotion {
                    flight = .midway
                } else {
                    flight = Flight(time: timeline.date.timeIntervalSince(departure ?? timeline.date))
                }
                draw(flight, in: context, size: size)
            }
        }
        .background { SpaceView(seed: 3) }
        .onAppear { departure = .now }
        .onDisappear { departure = nil }
        .accessibilityHidden(true)
    }

    private func draw(_ flight: Flight, in context: GraphicsContext, size: CGSize) {
        let route = Route(size: size)
        let unit = size.height
        func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: size.width * x, y: size.height * y)
        }

        drawHome(at: place(0.07, 1.1), unit: unit, in: context)

        let next = place(0.88, 0.2)
        context.drawGlow(
            Palette.comet,
            at: next,
            from: unit * 0.11,
            to: unit * (0.24 + 0.1 * flight.arrival),
            strength: 0.4 + 0.5 * flight.arrival
        )
        context.fill(Path(ellipseIn: CGRect(center: next, radius: unit * 0.125)), with: .radialGradient(
            Gradient(colors: [Color(hex: 0xA8E4FF), Color(hex: 0x3A8FD0), Color(hex: 0x173C73)]),
            center: CGPoint(x: next.x - unit * 0.05, y: next.y - unit * 0.055),
            startRadius: 0,
            endRadius: unit * 0.2
        ))

        context.stroke(
            route.path,
            with: .color(Palette.ice.opacity(0.42)),
            style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: [0.1, 9])
        )

        // What to steer around.
        context.drawMoon(
            at: CGPoint(x: size.width * 0.655, y: unit * (0.27 + 0.014 * sin(flight.time * 1.2))),
            radius: unit * 0.145
        )
        context.drawUFO(
            at: CGPoint(x: size.width * 0.335, y: unit * (0.74 + 0.016 * sin(flight.time * 1.5 + 1))),
            halfWidth: unit * 0.185,
            tilt: .degrees(5 + 3 * sin(flight.time))
        )

        for position in Route.stars {
            let star = route.point(at: position)
            let passed = (flight.progress - position) / 0.07
            if passed <= 0 {
                context.drawGlow(Palette.gold, at: star, from: unit * 0.03, to: unit * 0.12, strength: 0.6)
                context.drawStar(at: star, radius: unit * 0.066)
            } else {
                drawPickup(at: star, age: passed, unit: unit, in: context)
                if flight.starsReturning > 0 {
                    context.drawStar(at: star, radius: unit * 0.066 * flight.starsReturning)
                }
            }
        }

        if flight.cometOpacity > 0 {
            var comet = context
            comet.opacity = flight.cometOpacity
            let samples = stride(from: max(flight.progress - 0.2, 0), through: flight.progress, by: 0.008)
            comet.drawComet(along: samples.map(route.point(at:)), headRadius: unit * 0.032)
        }
    }

    /// The little prince's planet, with his rose.
    private func drawHome(at center: CGPoint, unit: CGFloat, in context: GraphicsContext) {
        let radius = unit * 0.36
        let ground = Path(ellipseIn: CGRect(center: center, radius: radius))

        let root = CGPoint(x: center.x - radius * 0.08, y: center.y - radius * 0.97)
        let bloom = CGPoint(x: root.x + unit * 0.012, y: root.y - unit * 0.125)
        let green = Color(hex: 0x5FA86A)
        var stem = Path()
        stem.move(to: root)
        stem.addQuadCurve(to: bloom, control: CGPoint(x: root.x - unit * 0.018, y: root.y - unit * 0.07))
        context.stroke(stem, with: .color(green), style: StrokeStyle(lineWidth: unit * 0.013, lineCap: .round))
        var leaf = Path()
        let node = CGPoint(x: root.x - unit * 0.003, y: root.y - unit * 0.045)
        let leafTip = CGPoint(x: node.x + unit * 0.055, y: node.y - unit * 0.03)
        leaf.move(to: node)
        leaf.addQuadCurve(to: leafTip, control: CGPoint(x: node.x + unit * 0.015, y: node.y - unit * 0.04))
        leaf.addQuadCurve(to: node, control: CGPoint(x: node.x + unit * 0.045, y: node.y + unit * 0.005))
        context.fill(leaf, with: .color(green))
        for (x, y, size, hex) in [(0, 0, 0.036, 0xC22F4B), (-0.01, -0.008, 0.024, 0xE4506A), (0.004, -0.012, 0.013, 0xA31F3B)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
            let petal = CGPoint(x: bloom.x + x * unit, y: bloom.y + y * unit)
            context.fill(Path(ellipseIn: CGRect(center: petal, radius: size * unit)), with: .color(Color(hex: hex)))
        }

        context.fill(ground, with: .linearGradient(
            Gradient(colors: [Color(hex: 0xB5806F), Color(hex: 0x4A3040)]),
            startPoint: CGPoint(x: center.x, y: center.y - radius),
            endPoint: CGPoint(x: center.x, y: center.y - radius * 0.15)
        ))
        for (x, y, width) in [(0.3, -0.72, 0.13), (-0.12, -0.58, 0.09), (0.62, -0.52, 0.09)] as [(CGFloat, CGFloat, CGFloat)] {
            let crater = CGRect(
                x: center.x + (x - width) * radius,
                y: center.y + (y - width * 0.6) * radius,
                width: width * 2 * radius,
                height: width * 1.2 * radius
            )
            context.fill(Path(ellipseIn: crater), with: .color(Color(hex: 0x3B2433).opacity(0.5)))
        }
    }

    /// A star breaks into a ring of light and leaves its point behind.
    private func drawPickup(at star: CGPoint, age: Double, unit: CGFloat, in context: GraphicsContext) {
        if age < 1 {
            let ring = CGRect(center: star, radius: unit * (0.05 + 0.09 * age))
            context.stroke(Path(ellipseIn: ring), with: .color(Palette.gold.opacity(1 - age)), lineWidth: 2)
        }
        if age < 2.4 {
            let opacity = min(1, 2.4 - age)
            context.draw(
                Text("+1")
                    .font(.system(size: unit * 0.1, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.gold.opacity(opacity)),
                at: CGPoint(x: star.x, y: star.y - unit * (0.09 + 0.045 * age))
            )
        }
    }
}

/// Where the comet is in its lap. The lap ends with a pause while the stars come back.
private struct Flight {
    var time: TimeInterval
    var progress: Double
    var cometOpacity: Double
    var arrival: Double
    var starsReturning: Double

    static let midway = Flight(time: 0, progress: 0.44, cometOpacity: 1, arrival: 0, starsReturning: 0)

    init(time: TimeInterval) {
        func ramp(_ start: Double, _ end: Double) -> Double {
            min(max((time.truncatingRemainder(dividingBy: 9) - start) / (end - start), 0), 1)
        }
        let travelled = ramp(0.3, 6.9)
        self.time = time
        progress = travelled * travelled * (3 - 2 * travelled)
        cometOpacity = ramp(0, 0.5) * (1 - ramp(6.6, 7))
        arrival = ramp(6.6, 7) * (1 - ramp(7, 8.2))
        starsReturning = ramp(8.2, 8.9)
    }

    private init(time: TimeInterval, progress: Double, cometOpacity: Double, arrival: Double, starsReturning: Double) {
        self.time = time
        self.progress = progress
        self.cometOpacity = cometOpacity
        self.arrival = arrival
        self.starsReturning = starsReturning
    }
}

/// Over the aliens, under the moon. Points are fractions of the window, so the route fits any width.
private struct Route {
    let size: CGSize

    static let stars = [0.17, 0.335, 0.5, 0.665, 0.83]

    private static let curves: [[CGPoint]] = [
        [CGPoint(x: 0.14, y: 0.72), CGPoint(x: 0.22, y: 0.1), CGPoint(x: 0.4, y: 0.1), CGPoint(x: 0.5, y: 0.5)],
        [CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.6, y: 0.9), CGPoint(x: 0.76, y: 0.92), CGPoint(x: 0.845, y: 0.34)]
    ]

    private func scaled(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }

    var path: Path {
        var path = Path()
        path.move(to: scaled(Self.curves[0][0]))
        for curve in Self.curves {
            path.addCurve(to: scaled(curve[3]), control1: scaled(curve[1]), control2: scaled(curve[2]))
        }
        return path
    }

    func point(at position: Double) -> CGPoint {
        let curve = Self.curves[position < 0.5 ? 0 : 1]
        let t = position < 0.5 ? position * 2 : position * 2 - 1
        let weights = [pow(1 - t, 3), 3 * pow(1 - t, 2) * t, 3 * (1 - t) * t * t, t * t * t]
        let sum = zip(curve, weights).reduce(CGPoint.zero) { sum, next in
            CGPoint(x: sum.x + next.0.x * next.1, y: sum.y + next.0.y * next.1)
        }
        return scaled(sum)
    }
}
