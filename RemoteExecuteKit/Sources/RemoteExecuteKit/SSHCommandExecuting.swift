import Foundation

/// Seam for executing a command over SSH so view models can run against live or synthetic clients.
public protocol SSHCommandExecuting: Sendable {
    func executeCommand(_ command: String, config: SSHConnectionConfig) async throws -> SSHCommandResult
}
