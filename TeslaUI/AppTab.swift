//
//  AppTab.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import Foundation

/// The app's two top-level screens, used as the `Tab` values for the one
/// real system `TabView` in `ContentView`.
enum AppTab: CaseIterable, Hashable {
    case app
    case nav

    var title: String {
        switch self {
        case .app: return "App"
        case .nav: return "Nav"
        }
    }

    var systemImage: String {
        switch self {
        case .app: return "square.grid.2x2"
        case .nav: return "location.north.line"
        }
    }
}
