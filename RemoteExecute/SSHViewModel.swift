//
//  SSHViewModel.swift
//  RemoteExecute
//
//  Created by Vernon Stinebaker on 9/14/25.
//


import SwiftUI
import Combine
import Logging

@MainActor
class SSHViewModel: ObservableObject {
    @EnvironmentObject private var settings: SettingsStore
    @Published var host: String = "orangepi"
    @Published var port: String = "22"
    @Published var username: String = "orangepi"
    @Published var password: String = "orangepi"
    @Published var command: String = "cat /proc/version"
    
    @Published var isExecuting: Bool = false
    @Published var resultOutput: String = ""
    @Published var exitCode: Int = -1
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""
    
    private let logger = Logger(label: "com.remotecommand.ui")
    private let sshClient = SSHClient()
    private var executionTask: Task<Void, Never>?
    
    var canExecute: Bool {
        !host.isEmpty && !port.isEmpty && !username.isEmpty && !password.isEmpty && !command.isEmpty
    }
    
    func executeCommand() {
        guard !isExecuting else { return }
        
        executionTask?.cancel()
        
        executionTask = Task {
            await execute()
        }
    }
    
    @MainActor
    private func execute() async {
        // Pull timeout & maybe last connection
        let effectiveTimeout = settings.sshTimeout
        guard let portInt = Int(port) else {
            showError("Invalid port number")
            return
        }
        
        isExecuting = true
        resultOutput = ""
        exitCode = -1
        
        let config = SSHConnectionConfig(
            host: host,
            port: portInt,
            username: username,
            password: password,
             timeout: effectiveTimeout
        )
        
        logger.info("Executing command: \(command) on \(host):\(portInt)")
        
        do {
            let result = try await sshClient.executeCommand(command, config: config)
            
            resultOutput = result.output
            exitCode = result.exitCode
            logger.info("Command completed with exit code: \(result.exitCode)")
            if settings.rememberConnection {
                settings.lastHost = host
                settings.lastPort = port
                settings.lastUser = username
            }
            
        } catch is CancellationError {
            logger.info("Command was cancelled.")
        } catch SSHClientError.connectionFailed(let message) {
            showError("Connection failed: \(message)")
        } catch SSHClientError.authenticationFailed(let message) {
            showError("Authentication failed: \(message)")
        } catch SSHClientError.commandExecutionFailed(let message) {
            showError("Command execution failed: \(message)")
        } catch SSHClientError.timeout {
            showError("Connection timeout")
        } catch {
            showError("Unexpected error: \(error.localizedDescription)")
        }
        
        isExecuting = false
    }
    
    func clearOutput() {
        resultOutput = ""
        exitCode = -1
    }
 
    
    @MainActor
    private func showError(_ message: String) {
        errorMessage = message
        showError = true
        logger.error("Error: \(message)")
    }
}
