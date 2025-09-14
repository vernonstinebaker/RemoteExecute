import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            Section(header: Text("Execution")) {
                HStack {
                    Text("Timeout (s)")
                    Spacer()
                    Stepper(value: $settings.sshTimeout, in: 5...600, step: 5) {
                        Text("\(Int(settings.sshTimeout))")
                            .monospacedDigit()
                    }
                    .frame(width: 160)
                }
                Toggle("Verbose Logging", isOn: $settings.verboseLogging)
            }

            Section(header: Text("Display")) {
                Toggle("Dark Terminal Theme", isOn: $settings.terminalDarkTheme)
            }

            Section(header: Text("Persistence")) {
                Toggle("Remember Connection", isOn: $settings.rememberConnection)
            }

            if settings.rememberConnection {
                Section(header: Text("Last Connection")) {
                    LabeledContent("Host") { Text(settings.lastHost.isEmpty ? "–" : settings.lastHost) }
                    LabeledContent("Port") { Text(settings.lastPort) }
                    LabeledContent("User") { Text(settings.lastUser.isEmpty ? "–" : settings.lastUser) }
                }
            }
        }
        .navigationTitle("Settings")
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 360)
        #endif
    }
}
