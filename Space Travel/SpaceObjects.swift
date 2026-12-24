//
//  SpaceObjects.swift
//  Space Travel
//
//  The things a player meets in the game, redrawn as vectors so the rules can show them.
//

import SwiftUI

enum SpaceObject: UInt64 {
    case comet, star, shield, moon, ufo
}

/// A small round window with one object drifting in it.
struct ObjectPorthole: View {
    let object: SpaceObject
    let diameter: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOnScreen = false

    var body: some View {
        Porthole(outline: Circle(), rim: diameter * 0.075) {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !isOnScreen)) { timeline in
                Canvas { context, size in
                    let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                    draw(in: context, size: size, time: time)
                }
            }
            .background { SpaceView(seed: object.rawValue + 11) }
        }
        .frame(width: diameter, height: diameter)
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .accessibilityHidden(true)
    }

    private func draw(in context: GraphicsContext, size: CGSize, time: TimeInterval) {
        let unit = size.width
        // Each window drifts out of step with its neighbours.
        let phase = time + Double(object.rawValue) * 1.7
        let center = CGPoint(x: unit * 0.5, y: unit * (0.5 + 0.022 * sin(phase * 1.3)))

        switch object {
        case .comet:
            // A figure of eight: the player can be dragged in every direction.
            let head = phase * 1.5 + 0.9
            let points = stride(from: 1.5, through: 0, by: -0.06).map { lag -> CGPoint in
                let angle = head - lag
                return CGPoint(
                    x: unit * (0.5 + 0.27 * cos(angle)),
                    y: unit * (0.5 + 0.2 * sin(angle * 2))
                )
            }
            context.drawComet(along: points, headRadius: unit * 0.05)
        case .star:
            context.drawGlow(Palette.gold, at: center, from: unit * 0.1, to: unit * 0.44, strength: 0.6)
            context.drawStar(at: center, radius: unit * 0.27, rotation: .degrees(7 * sin(phase * 0.9)))
        case .shield:
            context.drawGlow(Palette.shield, at: center, from: unit * 0.12, to: unit * 0.44, strength: 0.55)
            context.drawShield(at: center, height: unit * 0.5)
        case .moon:
            context.drawMoon(at: center, radius: unit * 0.25)
        case .ufo:
            context.drawUFO(
                at: CGPoint(x: center.x, y: center.y + unit * 0.02),
                halfWidth: unit * 0.33,
                tilt: .degrees(6 + 3 * sin(phase * 1.1))
            )
        }
    }
}

extension GraphicsContext {
    /// Light falling off from an object's edge. A gradient rather than a blur, so it is cheap to redraw every frame.
    func drawGlow(_ color: Color, at center: CGPoint, from edge: CGFloat, to radius: CGFloat, strength: Double) {
        fill(
            Path(ellipseIn: CGRect(center: center, radius: radius)),
            with: .radialGradient(
                Gradient(colors: [color.opacity(strength), color.opacity(strength * 0.36), color.opacity(0)]),
                center: center,
                startRadius: edge,
                endRadius: radius
            )
        )
    }

    /// The faceted gold star. Every point has a lit and a shaded side, as in the game.
    func drawStar(at center: CGPoint, radius: CGFloat, rotation: Angle = .zero) {
        func angle(_ index: Int) -> Double {
            rotation.radians - .pi / 2 + Double(index) * .pi / 5
        }
        let corners = (0..<10).map { index -> CGPoint in
            let reach = index.isMultiple(of: 2) ? radius : radius * 0.46
            return CGPoint(x: center.x + cos(angle(index)) * reach, y: center.y + sin(angle(index)) * reach)
        }

        let outline = Path(closed: corners)
        let base = Color(red: 0.86, green: 0.6, blue: 0.2)
        fill(outline, with: .color(base))
        stroke(outline, with: .color(base), style: StrokeStyle(lineWidth: radius * 0.12, lineJoin: .round))

        for index in 0..<10 {
            // A facet leans away from its point's ridge; light comes from the upper left.
            let leadsWithTip = index.isMultiple(of: 2)
            let ridge = angle(leadsWithTip ? index : index + 1)
            let side: Double = leadsWithTip ? 1 : -1
            let light = (0.5 * sin(ridge) - 0.86 * cos(ridge)) * side
            let shade = (light + 1) / 2
            let color = Color(
                red: 0.66 + 0.34 * shade,
                green: 0.4 + 0.48 * shade,
                blue: 0.12 + 0.4 * shade
            )
            fill(Path(closed: [center, corners[index], corners[(index + 1) % 10]]), with: .color(color))
        }
    }

    /// Faceted like the star, so the two things worth having look like a pair.
    func drawShield(at center: CGPoint, height: CGFloat) {
        func half(_ side: CGFloat, scale: CGFloat) -> Path {
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: center.x + x * side * scale * height / 2, y: center.y + y * scale * height / 2)
            }
            var path = Path()
            path.move(to: point(0, -1))
            path.addQuadCurve(to: point(0.82, -0.7), control: point(0.4, -0.72))
            path.addLine(to: point(0.82, 0))
            path.addCurve(to: point(0, 1), control1: point(0.8, 0.5), control2: point(0.4, 0.84))
            path.closeSubpath()
            return path
        }
        fill(half(-1, scale: 1), with: .color(Color(hex: 0xC4FFF0)))
        fill(half(1, scale: 1), with: .color(Color(hex: 0x52CDB4)))
        fill(half(-1, scale: 0.72), with: .color(Color(hex: 0x6FE3CB)))
        fill(half(1, scale: 0.72), with: .color(Color(hex: 0x2C9688)))
    }

    /// A grey moon with the warm warning glow it has in the game.
    func drawMoon(at center: CGPoint, radius: CGFloat) {
        drawGlow(Palette.ember, at: center, from: radius * 0.92, to: radius * 1.7, strength: 0.9)

        func spot(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
            Path(ellipseIn: CGRect(
                x: center.x + (x - width) * radius,
                y: center.y + (y - height) * radius,
                width: width * 2 * radius,
                height: height * 2 * radius
            ))
        }

        var disc = self
        disc.clip(to: spot(0, 0, 1, 1))
        disc.fill(spot(0, 0, 1, 1), with: .radialGradient(
            Gradient(colors: [Color(hex: 0xE9E4DC), Color(hex: 0xB4AFAA), Color(hex: 0x5D5A63)]),
            center: CGPoint(x: center.x - radius * 0.4, y: center.y - radius * 0.45),
            startRadius: 0,
            endRadius: radius * 1.65
        ))
        // Added to one path so that the dark seas run into each other.
        var seas = Path()
        for (x, y, width, height) in [
            (-0.34, -0.34, 0.3, 0.24), (-0.05, -0.46, 0.26, 0.17), (-0.52, 0, 0.2, 0.3), (-0.26, 0.02, 0.2, 0.17),
            (0.36, -0.2, 0.22, 0.18), (0.5, 0.06, 0.17, 0.2)
        ] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            seas.addPath(spot(x, y, width, height))
        }
        disc.fill(seas, with: .color(Color(hex: 0x57545E).opacity(0.36)))
        for (x, y, size) in [(-0.08, 0.58, 0.14), (0.4, 0.52, 0.09), (0.12, 0.2, 0.07)] as [(CGFloat, CGFloat, CGFloat)] {
            disc.fill(spot(x, y, size, size), with: .color(Color(hex: 0xF3EFE8).opacity(0.75)))
            disc.fill(spot(x + 0.025, y + 0.03, size * 0.76, size * 0.76), with: .color(Color(hex: 0x77737B)))
        }
    }

    func drawUFO(at center: CGPoint, halfWidth: CGFloat, tilt: Angle) {
        let ink = Color(hex: 0x2A1A45)
        var ship = self
        ship.translateBy(x: center.x, y: center.y)
        ship.rotate(by: tilt)
        ship.scaleBy(x: halfWidth, y: halfWidth)

        func oval(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: x - width, y: y - height, width: width * 2, height: height * 2))
        }
        func inked(_ path: Path, _ shading: GraphicsContext.Shading) {
            ship.fill(path, with: shading)
            ship.stroke(path, with: .color(ink), lineWidth: 0.055)
        }

        ship.fill(
            Path(closed: [
                CGPoint(x: -0.3, y: 0.2), CGPoint(x: 0.3, y: 0.2), CGPoint(x: 0.62, y: 1.3), CGPoint(x: -0.62, y: 1.3)
            ]),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFD94F).opacity(0.85), Color(hex: 0xFFD94F).opacity(0)]),
                startPoint: CGPoint(x: 0, y: 0.2),
                endPoint: CGPoint(x: 0, y: 1.3)
            )
        )

        inked(oval(0, 0.13, 0.62, 0.2), .color(Color(hex: 0x7F7E95)))
        inked(oval(0, 0, 1, 0.26), .linearGradient(
            Gradient(colors: [Color(hex: 0xEDEDF4), Color(hex: 0xA3A3B8)]),
            startPoint: CGPoint(x: 0, y: -0.26),
            endPoint: CGPoint(x: 0, y: 0.26)
        ))
        for (x, y) in [(-0.74, 0.06), (-0.39, 0.13), (0, 0.155), (0.39, 0.13), (0.74, 0.06)] as [(CGFloat, CGFloat)] {
            inked(oval(x, y, 0.085, 0.055), .color(Color(hex: 0xFFC94A)))
        }

        // The cockpit: rim, pilot, then the glass over both.
        let cockpit = oval(0, -0.1, 0.55, 0.13)
        ship.fill(cockpit, with: .color(ink))
        inked(oval(0, -0.13, 0.17, 0.12), .color(Color(hex: 0x86C92B)))
        inked(oval(0, -0.4, 0.27, 0.27), .color(Color(hex: 0xA4DE3A)))
        for side in [-1, 1] as [CGFloat] {
            var eye = ship
            eye.translateBy(x: side * 0.12, y: -0.38)
            eye.rotate(by: .degrees(side * -28))
            eye.fill(oval(0, 0, 0.075, 0.12), with: .color(ink))
            ship.fill(oval(side * 0.12 - 0.02, -0.43, 0.022, 0.022), with: .color(.white.opacity(0.9)))
        }

        var dome = Path()
        dome.move(to: CGPoint(x: -0.55, y: -0.1))
        dome.addCurve(to: CGPoint(x: 0, y: -0.82), control1: CGPoint(x: -0.55, y: -0.55), control2: CGPoint(x: -0.32, y: -0.82))
        dome.addCurve(to: CGPoint(x: 0.55, y: -0.1), control1: CGPoint(x: 0.32, y: -0.82), control2: CGPoint(x: 0.55, y: -0.55))
        ship.fill(dome, with: .color(Color(hex: 0x6DC0F5).opacity(0.36)))
        ship.stroke(dome, with: .color(ink), lineWidth: 0.055)
        var shine = Path()
        shine.move(to: CGPoint(x: 0.27, y: -0.62))
        shine.addQuadCurve(to: CGPoint(x: 0.42, y: -0.3), control: CGPoint(x: 0.4, y: -0.5))
        ship.stroke(shine, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 0.07, lineCap: .round))
    }

    /// The pale blue trail the player leaves in the game. `points` run from tail to head.
    func drawComet(along points: [CGPoint], headRadius: CGFloat) {
        guard let tail = points.first, let head = points.last, points.count > 2 else { return }

        var upper: [CGPoint] = []
        var lower: [CGPoint] = []
        for index in points.indices {
            let before = points[max(index - 1, 0)]
            let after = points[min(index + 1, points.count - 1)]
            let length = max(hypot(after.x - before.x, after.y - before.y), 0.001)
            let width = headRadius * CGFloat(index) / CGFloat(points.count - 1)
            let across = CGPoint(x: -(after.y - before.y) / length * width, y: (after.x - before.x) / length * width)
            upper.append(CGPoint(x: points[index].x + across.x, y: points[index].y + across.y))
            lower.append(CGPoint(x: points[index].x - across.x, y: points[index].y - across.y))
        }
        fill(Path(closed: upper + lower.reversed()), with: .linearGradient(
            Gradient(colors: [Palette.comet.opacity(0), Palette.comet.opacity(0.9)]),
            startPoint: tail,
            endPoint: head
        ))
        drawGlow(Palette.comet, at: head, from: 0, to: headRadius * 3.4, strength: 0.8)
        fill(Path(ellipseIn: CGRect(center: head, radius: headRadius)), with: .color(Palette.ice))
    }
}

extension Path {
    init(closed points: [CGPoint]) {
        self.init()
        addLines(points)
        closeSubpath()
    }
}

extension CGRect {
    init(center: CGPoint, radius: CGFloat) {
        self.init(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }
}
