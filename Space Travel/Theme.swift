//
//  Theme.swift
//  Space Travel
//
//  The native screens are the inside of the ship: a flat indigo hull taken from the
//  launch art, with portholes looking out into space. Colours inside the portholes
//  are the game's own and keep their meaning: gold is score, teal is shield,
//  ember is danger, pale blue is the player's trail.
//

import SwiftUI

enum Palette {
    /// Shared with LaunchScreen.storyboard through the asset catalog.
    static let hull = Color(.hull)
    static let hullLit = Color(hex: 0x343A5E)
    static let hullShade = Color(hex: 0x1A1C32)

    static let ice = Color(hex: 0xE1F5FE)
    static let gold = Color(.accent)
    static let shield = Color(hex: 0x7CF0D4)
    static let ember = Color(hex: 0xFFAA78)
    static let comet = Color(hex: 0x78C8FF)

    /// A porthole rim, lit from above.
    static let rim = LinearGradient(
        stops: [
            .init(color: Color(hex: 0x5E648A), location: 0),
            .init(color: Color(hex: 0x434969), location: 0.22),
            .init(color: Color(hex: 0x343954), location: 0.5),
            .init(color: Color(hex: 0x1F2238), location: 1)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Headings use the rounded face to match the lettering in the logo.
extension Font {
    static let screenTitle = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    static let sectionTitle = Font.system(.title2, design: .rounded, weight: .bold)
    static let ruleTitle = Font.system(.headline, design: .rounded, weight: .semibold)
}

struct HullBackground: View {
    var body: some View {
        LinearGradient(
            stops: [
                .init(color: Palette.hullLit, location: 0),
                .init(color: Palette.hull, location: 0.4),
                .init(color: Palette.hullShade, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

/// A window in the hull. The rim catches light at the top and shades the glass below it.
struct Porthole<Outline: InsettableShape, Content: View>: View {
    let outline: Outline
    let rim: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        let glass = outline.inset(by: rim)

        content
            .clipShape(glass)
            .overlay {
                glass
                    .stroke(Color(hex: 0x0B0C1E).opacity(0.7), lineWidth: rim)
                    .blur(radius: rim * 0.7)
                    .offset(y: rim * 0.5)
                    .clipShape(glass)
            }
            .background { outline.fill(Palette.rim) }
    }
}

/// What a porthole looks out on: the sky from the launch art, with stars that stay put between redraws.
struct SpaceView: View {
    let seed: UInt64

    var body: some View {
        Canvas { context, size in
            let bounds = Path(CGRect(origin: .zero, size: size))
            let reach = max(size.width, size.height)

            context.fill(bounds, with: .linearGradient(
                Gradient(colors: [Color(hex: 0x0B0C1F), Color(hex: 0x131C40)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))

            func nebula(_ hex: UInt32, _ opacity: Double, x: CGFloat, y: CGFloat, radius: CGFloat) {
                context.fill(bounds, with: .radialGradient(
                    Gradient(colors: [Color(hex: hex).opacity(opacity), Color(hex: hex).opacity(0)]),
                    center: CGPoint(x: size.width * x, y: size.height * y),
                    startRadius: 0,
                    endRadius: reach * radius
                ))
            }
            nebula(0x1F6FB5, 0.6, x: 0.08, y: 0.55, radius: 0.55)
            nebula(0x8A55A8, 0.5, x: 0.02, y: 1.0, radius: 0.42)
            nebula(0x3FA9E0, 0.45, x: 0.78, y: 1.1, radius: 0.5)

            var random = SeededGenerator(seed: seed)
            let count = Int(18 + size.width * size.height / 1_100)
            for _ in 0..<count {
                let radius = CGFloat.random(in: 0.35...1.15, using: &random)
                let star = CGRect(
                    x: .random(in: 0...size.width, using: &random),
                    y: .random(in: 0...size.height, using: &random),
                    width: radius * 2,
                    height: radius * 2
                )
                let opacity = Double.random(in: 0.25...0.9, using: &random)
                context.fill(Path(ellipseIn: star), with: .color(.white.opacity(opacity)))
            }
        }
    }
}

/// SplitMix64, so a porthole shows the same sky every time it is drawn.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
