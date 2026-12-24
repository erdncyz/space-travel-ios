//
//  AboutScreen.swift
//  Space Travel
//

import SwiftUI

struct AboutScreen: View {
    @Environment(\.verticalSizeClass) private var heightClass
    @Environment(\.dynamicTypeSize) private var typeSize

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
    }

    private var versionNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }

    var body: some View {
        // Side by side on a phone in landscape, where stacking would push the plate off the screen.
        let layout = heightClass == .compact
            ? AnyLayout(HStackLayout(spacing: 64))
            : AnyLayout(VStackLayout(spacing: 40))

        GeometryReader { proxy in
            ScrollView {
                layout {
                    Emblem(diameter: Emblem.diameter(fitting: proxy.size))
                        .accessibilityAddTraits(.isHeader)
                    nameplate
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { HullBackground() }
    }

    /// The ship's builder's plate.
    private var nameplate: some View {
        // One above the other at the largest text sizes, where half a plate can't hold "Versiyon".
        let isStacked = typeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(spacing: 16))
            : AnyLayout(HStackLayout(spacing: 0))

        return layout {
            entry("Versiyon", versionNumber)
            Rectangle()
                .fill(Palette.ice.opacity(0.14))
                .frame(width: isStacked ? nil : 1, height: isStacked ? 1 : nil)
            entry("Build", buildNumber)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 16)
        .frame(maxWidth: 280)
        .background {
            let plate = RoundedRectangle(cornerRadius: 22, style: .continuous)
            plate
                .fill(Palette.hullShade.opacity(0.7))
                .strokeBorder(Palette.rim, lineWidth: 2)
        }
    }

    private func entry(_ name: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(name)
                .font(.subheadline)
                .foregroundStyle(Palette.ice.opacity(0.72))
            Text(value)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(Palette.ice)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    AboutScreen()
        .preferredColorScheme(.dark)
}
