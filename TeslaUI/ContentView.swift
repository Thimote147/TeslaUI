//
//  ContentView.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab: AppTab = .app
    @State private var routePlanner = RoutePlanner()
    @State private var locationManager = LocationManager()

    var body: some View {
        // A single, real system tab bar for both tabs, in every orientation
        // and window size — its position/style is entirely up to the OS
        // (e.g. iPadOS moves it to the top in wide windows), but it's
        // always the same one bar, never swapped out for a custom one.
        TabView(selection: $selectedTab) {
            Tab("App", systemImage: "square.grid.2x2", value: AppTab.app) {
                AppView()
            }

            Tab("Nav", systemImage: "location.north.line", value: AppTab.nav) {
                NavView(routePlanner: routePlanner, locationManager: locationManager)
            }
        }
        .onAppear {
            locationManager.requestPermission()
        }
    }
}

#Preview {
    ContentView()
}
