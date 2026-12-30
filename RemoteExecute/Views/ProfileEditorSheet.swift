import RemoteExecuteKit
import SwiftUI

struct ProfileEditorSheet: View {
    let existingProfile: SSHConnectionProfile?
    let onSave: (SSHConnectionProfile) -> Void
    let onCancel: () -> Void

    @State private var name: String
    @State private var host: String
    @State private var portText: String
    @State private var username: String
    @State private var defaultCommand: String
    @State private var note: String
    @State private var validationMessage: String?

    init(
        existingProfile: SSHConnectionProfile?,
        prefillHost: String = "",
        prefillPort: Int = SSHConnectionConfig.defaultPort,
        prefillUsername: String = "",
        prefillCommand: String = "uname -a",
        onSave: @escaping (SSHConnectionProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.existingProfile = existingProfile
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: existingProfile?.name ?? "")
        _host = State(initialValue: existingProfile?.host ?? prefillHost)
        _portText = State(initialValue: "\(existingProfile?.port ?? prefillPort)")
        _username = State(initialValue: existingProfile?.username ?? prefillUsername)
        _defaultCommand = State(initialValue: existingProfile?.defaultCommand ?? prefillCommand)
        _note = State(initialValue: existingProfile?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Host Profile") {
                    TextField("Display Name (e.g. App Server)", text: $name)
                    TextField("Host or IP (e.g. app-01.example.com)", text: $host)
                        .disableAutocorrection(true)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                    TextField("Port", text: $portText)
                    #if os(iOS)
                        .keyboardType(.numberPad)
                    #endif
                    TextField("Username", text: $username)
                        .disableAutocorrection(true)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                }

                Section("Defaults") {
                    TextField("Default Command", text: $defaultCommand)
                        .font(.system(.body, design: .monospaced))
                        .disableAutocorrection(true)
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                    TextField("Note (optional)", text: $note)
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .font(.caption)
                            .foregroundStyle(AppTheme.danger)
                    }
                }

                Section {
                    Label("Passwords are never stored in saved host profiles.", systemImage: "lock.shield")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(existingProfile == nil ? "Add Host" : "Edit Host")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        commitSave()
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 380)
        #endif
    }

    private func commitSave() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            validationMessage = "Enter a display name for this host."
            return
        }
        let validHost: String
        let validPort: Int
        do {
            validHost = try SSHConnectionConfig.validateHost(host)
            validPort = try SSHConnectionConfig.validatePort(portText)
        } catch {
            validationMessage = error.errorDescription
            return
        }
        let trimmedUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUser.isEmpty else {
            validationMessage = "Enter an SSH username."
            return
        }

        let saved = SSHConnectionProfile(
            id: existingProfile?.id ?? UUID(),
            name: trimmedName,
            host: validHost,
            port: validPort,
            username: trimmedUser,
            defaultCommand: defaultCommand.trimmingCharacters(in: .whitespacesAndNewlines),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        onSave(saved)
    }
}
