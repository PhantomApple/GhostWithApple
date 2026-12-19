//
//  testios1App.swift
//  testios1
//
//  Created by Никита Кузин on 20.04.2025.
//

import SwiftUI

@main
struct testios1App: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
    }
}
