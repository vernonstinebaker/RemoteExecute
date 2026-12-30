import RemoteExecuteKit
import SwiftUI

@main
struct RemoteExecuteApp: App {
    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView(appModel: appModel)
                .environment(appModel)
                .environment(appModel.settings)
                .environment(appModel.viewModel)
                .preferredColorScheme(appModel.settings.appAppearance.colorScheme)
        }
        #if os(macOS)
        .defaultSize(width: 1060, height: 700)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Run Command") {
                    appModel.viewModel.executeCommand()
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(!appModel.viewModel.canExecute)

                Button("Stop Command") {
                    appModel.viewModel.cancelExecution()
                }
                .keyboardShortcut(".", modifiers: [.command])
                .disabled(!appModel.viewModel.isExecuting)

                Button("Clear Output") {
                    appModel.viewModel.clearOutput()
                }
                .keyboardShortcut("k", modifiers: [.command])
                .disabled(!appModel.viewModel.hasOutput)

                Button("Copy Output") {
                    appModel.viewModel.copyOutput()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(appModel.viewModel.displayedOutput.isEmpty)
            }
        }
        #endif

        #if os(macOS)
            Settings {
                SettingsView(
                    settings: appModel.settings,
                    viewModel: appModel.viewModel,
                    initialSection: appModel.initialSettingsTab ?? .general
                )
                .preferredColorScheme(appModel.settings.appAppearance.colorScheme)
            }
        #endif
    }
}

private extension AppAppearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
