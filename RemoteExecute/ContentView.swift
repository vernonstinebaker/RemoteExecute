import SwiftUI

public struct ContentView: View {
    @StateObject private var viewModel = SSHViewModel()
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init() {}

    public var body: some View {
        Group {
            #if os(macOS)
            NavigationSplitView {
                MasterView(viewModel: viewModel)
            } detail: {
                ResultView(viewModel: viewModel)
            }
            #else
            if horizontalSizeClass == .compact {
                // Single-column iPhone style with inline results
                NavigationView { // keep nav styling for title
                    MasterView(viewModel: viewModel)
                }
            } else {
                // iPad (regular width) split view
                NavigationSplitView {
                    MasterView(viewModel: viewModel)
                } detail: {
                    ResultView(viewModel: viewModel)
                }
            }
            #endif
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
    }
}

struct MasterView: View {
    @ObservedObject var viewModel: SSHViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    var body: some View {
        VStack(spacing: 20) {
            ConnectionSettingsView(viewModel: viewModel)
            Divider()
            CommandExecutionView(viewModel: viewModel)
            if horizontalSizeClass == .compact { // iPhone layout
                Divider()
                ResultInlineView(viewModel: viewModel)
            }
            Spacer()
        }
        .padding()
        .navigationTitle("Remote Command")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct ConnectionSettingsView: View {
    @ObservedObject var viewModel: SSHViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connection Settings")
                .font(.headline)
            
            HStack {
                Text("Host:")
                    .frame(width: 80, alignment: .trailing)
                TextField("hostname or IP", text: $viewModel.host)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            HStack {
                Text("Port:")
                    .frame(width: 80, alignment: .trailing)
                TextField("22", text: $viewModel.port)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 100)
            }
            
            HStack {
                Text("Username:")
                    .frame(width: 80, alignment: .trailing)
                TextField("username", text: $viewModel.username)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            HStack {
                Text("Password:")
                    .frame(width: 80, alignment: .trailing)
                SecureField("password", text: $viewModel.password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
        }
    }
}

struct CommandExecutionView: View {
    @ObservedObject var viewModel: SSHViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Command Execution")
                .font(.headline)
            
            HStack {
                Text("Command:")
                    .frame(width: 80, alignment: .trailing)
                TextField("command to execute", text: $viewModel.command)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            HStack {
                Spacer()
                Button(action: {
                    viewModel.executeCommand()
                }) {
                    HStack {
                        if viewModel.isExecuting {
                            ProgressView()
                                .scaleEffect(0.8)
                                .padding(.trailing, 4)
                        }
                        Text(viewModel.isExecuting ? "Executing..." : "Execute")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isExecuting || !viewModel.canExecute)
            }
        }
    }
}

struct ResultView: View {
    @ObservedObject var viewModel: SSHViewModel
    
    var body: some View {
        ResultContent(viewModel: viewModel)
            .padding()
            .navigationTitle("Output")
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
    }
}

// Shared result UI so we can embed inline for compact width
private struct ResultContent: View {
    @ObservedObject var viewModel: SSHViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if viewModel.isExecuting && viewModel.resultOutput.isEmpty {
                HStack {
                    Spacer()
                    ProgressView("Executing...")
                    Spacer()
                }
                .frame(minHeight: 120)
            } else if !viewModel.resultOutput.isEmpty {
                HStack {
                    Text("Results:")
                        .font(.headline)
                    Spacer()
                    if viewModel.exitCode >= 0 {
                        Text("Exit: \(viewModel.exitCode)")
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((viewModel.exitCode == 0 ? Color.green : Color.red).opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                ScrollView {
                    Text(viewModel.resultOutput.isEmpty ? "(no output)" : viewModel.resultOutput)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                }
                .frame(minHeight: 160, maxHeight: .infinity)
            } else {
                Text("No results yet.")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
            }
        }
    }
}

private struct ResultInlineView: View {
    @ObservedObject var viewModel: SSHViewModel
    var body: some View {
        GroupBox(label: Label("Output", systemImage: "terminal")) {
            ResultContent(viewModel: viewModel)
        }
    }
}
