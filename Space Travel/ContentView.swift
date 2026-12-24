//
//  ContentView.swift
//  Space Travel
//
//  Created by Erdinç Yılmaz on 15.02.2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            GameScreen()
                .hullTabBar()
                .tabItem {
                    Label("Oyun", systemImage: "gamecontroller.fill")
                }

            HowToPlayScreen()
                .hullTabBar()
                .tabItem {
                    Label("Nasıl Oynanır", systemImage: "hand.draw.fill")
                }

            AboutScreen()
                .hullTabBar()
                .tabItem {
                    Label("Hakkında", systemImage: "info.circle.fill")
                }
        }
        .tint(Palette.gold)
    }
}

private extension View {
    /// From iOS 26 the tab bar is glass and takes its colour from the screen behind it.
    /// Before that it is a solid strip, so it is painted as part of the hull.
    @ViewBuilder
    func hullTabBar() -> some View {
        if #available(iOS 26, *) {
            self
        } else {
            self
                .toolbarBackground(Palette.hullShade, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
        }
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
