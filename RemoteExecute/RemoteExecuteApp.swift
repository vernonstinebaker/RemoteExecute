//
//  RemoteExecuteApp.swift
//  RemoteExecute
//
//  Created by Vernon Stinebaker on 9/14/25.
//

import SwiftUI

@main
struct RemoteExecuteApp: App {
    @StateObject private var settings = SettingsStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView(settings: settings)
                .environmentObject(settings)
        }
        #if os(macOS)
        Settings {
            SettingsView(settings: settings)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Run Command") {
                    NotificationCenter.default.post(name: .runShortcut, object: nil)
                }.keyboardShortcut("r", modifiers: [.command])
                Button("Clear Output") {
                    NotificationCenter.default.post(name: .clearShortcut, object: nil)
                }.keyboardShortcut("k", modifiers: [.command])
                Divider()
                Button("Settings") {
                    NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
                }.keyboardShortcut(",", modifiers: [.command])
            }
        }
        #endif
    }
}
