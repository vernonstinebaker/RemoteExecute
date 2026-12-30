import Foundation
@testable import RemoteExecuteKit
import Testing

@Suite("SSHConnectionConfig Validation")
struct SSHConnectionConfigTests {
    @Test func `Valid inputs are trimmed and accepted`() throws {
        let config = try SSHConnectionConfig.validated(
            host: "  app-01.example.com \n",
            portText: " 2222 ",
            username: " deploy ",
            password: "secret",
            timeout: 45
        )
        #expect(config.host == "app-01.example.com")
        #expect(config.port == 2222)
        #expect(config.username == "deploy")
        #expect(config.password == "secret")
        #expect(config.timeout == 45)
        #expect(config.endpointKey == "app-01.example.com:2222")
    }

    @Test(arguments: ["", "   ", "\t\n", "bad host.example.com", "host;rm -rf /", "host\nname", "-flag.example.com"])
    func `Rejects invalid hosts`(rawHost: String) {
        #expect(throws: SSHClientError.invalidHost(rawHost.trimmingCharacters(in: .whitespacesAndNewlines))) {
            _ = try SSHConnectionConfig.validateHost(rawHost)
        }
    }

    @Test(arguments: ["", "abc", "0", "-1", "65536", "99999", "22.5", "22:22"])
    func `Rejects invalid ports`(rawPort: String) {
        #expect(throws: SSHClientError.invalidPort(rawPort.trimmingCharacters(in: .whitespacesAndNewlines))) {
            _ = try SSHConnectionConfig.validatePort(rawPort)
        }
    }

    @Test(arguments: [("1", 1), ("22", 22), ("2222", 2222), ("65535", 65535)])
    func `Accepts boundary ports`(rawPort: String, expected: Int) throws {
        let parsed = try SSHConnectionConfig.validatePort(rawPort)
        #expect(parsed == expected)
    }

    @Test func `IPv6 endpoint key is bracketed and lowercased`() throws {
        let config = try SSHConnectionConfig.validated(
            host: "2001:DB8::1",
            portText: "22",
            username: "ops",
            password: "pw"
        )
        #expect(config.endpointKey == "[2001:db8::1]:22")
    }

    @Test func `Rejects empty username or password`() {
        #expect(throws: SSHClientError.invalidCredentials("Username cannot be empty.")) {
            _ = try SSHConnectionConfig.validated(host: "example.com", portText: "22", username: "  ", password: "pw")
        }
        #expect(throws: SSHClientError.invalidCredentials("Password cannot be empty.")) {
            _ = try SSHConnectionConfig.validated(host: "example.com", portText: "22", username: "ops", password: "")
        }
    }

    @Test func `Rejects blank command and trims valid command`() throws {
        #expect(throws: SSHClientError.invalidCommand) {
            _ = try SSHConnectionConfig.validatedCommand("   \n\t ")
        }
        #expect(try SSHConnectionConfig.validatedCommand("  uptime  ") == "uptime")
    }

    @Test func `Clamps timeout into safe bounds`() throws {
        let low = try SSHConnectionConfig.validated(
            host: "example.com",
            portText: "22",
            username: "ops",
            password: "pw",
            timeout: 0.5
        )
        let high = try SSHConnectionConfig.validated(
            host: "example.com",
            portText: "22",
            username: "ops",
            password: "pw",
            timeout: 9999
        )
        #expect(low.timeout == 5)
        #expect(high.timeout == 600)
    }

    @Test func `Every SSHClientError has user-facing description`() {
        let cases: [SSHClientError] = [
            .connectionFailed("refused"),
            .authenticationFailed("bad password"),
            .commandExecutionFailed("pipe closed"),
            .channelCreationFailed("not session"),
            .hostKeyMismatch(
                host: "example.com",
                port: 22,
                expectedFingerprint: "SHA256:aaa",
                receivedFingerprint: "SHA256:bbb"
            ),
            .timeout(seconds: 30),
            .invalidHost("bad host"),
            .invalidPort("99999"),
            .invalidCredentials("Username cannot be empty."),
            .invalidCommand,
            .cancelled
        ]
        for error in cases {
            #expect(error.errorDescription?.isEmpty == false)
        }
    }
}
