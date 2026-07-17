//
//  AppView.swift
//  TeslaUI
//
//  Created by Thimoté Fétu on 17/07/2026.
//

import SwiftUI

struct AppView: View {
    var body: some View {
        VStack {
            Image(systemName: "square.grid.2x2")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("App")
        }
        .padding()
    }
}

#Preview {
    AppView()
}
