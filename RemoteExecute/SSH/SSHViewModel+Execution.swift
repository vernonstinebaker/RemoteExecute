import Foundation
import RemoteExecuteKit

extension SSHViewModel {
    func executeCommand() {
        guard !isExecuting else { return }
        let validatedConfig: SSHConnectionConfig
        let validatedCommand: String
        do {
            validatedConfig = try SSHConnectionConfig.validated(
                host: host,
                portText: port,
                username: username,
                password: password,
                timeout: settings.sshTimeout
            )
            validatedCommand = try SSHConnectionConfig.validatedCommand(command)
        } catch {
            activeError = error
            settings.recordDiagnostic(level: .warning, category: "validate", message: error.localizedDescription)
            return
        }

        let runID = UUID()
        prepareForExecution(runID: runID, command: validatedCommand, endpoint: validatedConfig.endpointKey)
        executionTask?.cancel()
        executionTask = Task {
            await performExecution(runID: runID, command: validatedCommand, config: validatedConfig)
        }
    }

    func cancelExecution() {
        guard isExecuting else { return }
        activeRunID = nil
        executionTask?.cancel()
        executionTask = nil
        isExecuting = false
        settings.recordDiagnostic(level: .info, category: "exec", message: "Command cancelled by user")
    }

    func clearOutput() {
        stdout = ""
        stderr = ""
        exitCode = nil
        executionDuration = nil
        lastHostFingerprint = nil
        lastHostTrustStatus = nil
        lastExecutedCommand = nil
        wasTruncated = false
        outputFilter = .combined
        activeError = nil
    }

    private func prepareForExecution(runID: UUID, command: String, endpoint: String) {
        activeRunID = runID
        isExecuting = true
        activeError = nil
        mismatchedHostError = nil
        stdout = ""
        stderr = ""
        exitCode = nil
        executionDuration = nil
        lastHostFingerprint = nil
        lastHostTrustStatus = nil
        lastExecutedCommand = command
        wasTruncated = false
        outputFilter = .combined
        settings.recordDiagnostic(level: .info, category: "exec", message: "Executing command on \(endpoint)")
    }

    private func performExecution(runID: UUID, command: String, config: SSHConnectionConfig) async {
        do {
            let result = try await sshClient.executeCommand(command, config: config)
            guard activeRunID == runID else { return }
            await applyExecutionResult(result, command: command, config: config)
        } catch {
            guard activeRunID == runID else { return }
            handleExecutionError(error)
        }

        if activeRunID == runID {
            activeRunID = nil
            executionTask = nil
            isExecuting = false
        }
    }

    private func applyExecutionResult(
        _ result: SSHCommandResult,
        command: String,
        config: SSHConnectionConfig
    ) async {
        stdout = result.stdout
        stderr = result.stderr
        exitCode = result.exitCode
        executionDuration = result.executionTime
        lastHostFingerprint = result.hostFingerprint
        lastHostTrustStatus = result.hostTrustStatus
        wasTruncated = result.wasTruncated

        if settings.rememberConnection {
            settings.lastHost = config.host
            settings.lastPort = "\(config.port)"
            settings.lastUser = config.username
            settings.lastCommand = command
        }

        let entry = CommandHistoryEntry(
            host: config.host,
            port: config.port,
            username: config.username,
            command: command,
            stdout: result.stdout,
            stderr: result.stderr,
            exitCode: result.exitCode,
            executionTime: result.executionTime,
            wasTruncated: result.wasTruncated
        )
        history = CommandHistoryEntry.appending(entry, to: history)
        persistHistory()
        await refreshKnownHosts()

        settings.recordDiagnostic(
            level: result.isSuccess ? .info : .warning,
            category: "exec",
            message: "Finished exit=\(result.exitCode) in \(OutputProcessor.formatDuration(result.executionTime))"
        )
    }

    private func handleExecutionError(_ error: Error) {
        if error is CancellationError {
            settings.recordDiagnostic(level: .info, category: "exec", message: "Execution cancelled")
            return
        }
        if let sshError = error as? SSHClientError {
            switch sshError {
            case .hostKeyMismatch:
                mismatchedHostError = sshError
            case .cancelled:
                settings.recordDiagnostic(level: .info, category: "exec", message: "Execution cancelled")
                return
            default:
                activeError = sshError
            }
            settings.recordDiagnostic(level: .error, category: "exec", message: sshError.localizedDescription)
            return
        }
        let mapped = SSHClientError.commandExecutionFailed(error.localizedDescription)
        activeError = mapped
        settings.recordDiagnostic(level: .error, category: "exec", message: mapped.localizedDescription)
    }
}
