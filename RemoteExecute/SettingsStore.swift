import Foundation
import SwiftUI
import Combine
import Logging

final class SettingsStore: ObservableObject {
    @AppStorage("sshTimeout") var sshTimeout: Double = 60.0
    @AppStorage("verboseLogging") var verboseLogging: Bool = false
    @AppStorage("rememberConnection") var rememberConnection: Bool = true
    @AppStorage("terminalDarkTheme") var terminalDarkTheme: Bool = true
    @AppStorage("lastHost") var lastHost: String = ""
    @AppStorage("lastPort") var lastPort: String = "22"
    @AppStorage("lastUser") var lastUser: String = ""

    let logger = Logger(label: "com.remotecommand.settings")
}
