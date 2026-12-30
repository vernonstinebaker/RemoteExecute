import Foundation

/// Synthetic RFC 5737 / example-domain fixtures for offline tests and UI verification.
public enum DemoFixtures {
    public static let expectedFingerprint = "SHA256:4f8c9a12b3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b"
    public static let mismatchedFingerprint = "SHA256:9z8y7x6w5v4u3t2s1r0q9p8o7n6m5l4k3j2h1g0f9e8"

    public static let profiles: [SSHConnectionProfile] = [
        SSHConnectionProfile(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000101") ?? UUID(),
            name: "App Server",
            host: "app-01.example.com",
            port: 22,
            username: "deploy",
            defaultCommand: "uname -a && uptime && df -h",
            note: "Synthetic production-like web node"
        ),
        SSHConnectionProfile(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000102") ?? UUID(),
            name: "Database Replica",
            host: "db-01.example.com",
            port: 2222,
            username: "ops",
            defaultCommand: "df -h /var/lib/postgresql",
            note: "Synthetic replica on custom SSH port"
        ),
        SSHConnectionProfile(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000103") ?? UUID(),
            name: "Edge Proxy",
            host: "198.51.100.10",
            port: 22,
            username: "admin",
            defaultCommand: "systemctl status caddy --no-pager",
            note: "RFC 5737 documentation IP"
        )
    ]

    public static let knownHosts: [KnownHostEntry] = [
        KnownHostEntry(
            host: "app-01.example.com",
            port: 22,
            fingerprint: expectedFingerprint,
            algorithm: "ssh-ed25519",
            firstSeenAt: Date(timeIntervalSince1970: 1_765_000_000),
            lastSeenAt: Date(timeIntervalSince1970: 1_767_000_000)
        ),
        KnownHostEntry(
            host: "db-01.example.com",
            port: 2222,
            fingerprint: "SHA256:7d2e4f6a8b0c1d3e5f7a9b1c3d5e7f9a1b3c5d7e9f0",
            algorithm: "ssh-ed25519",
            firstSeenAt: Date(timeIntervalSince1970: 1_765_100_000),
            lastSeenAt: Date(timeIntervalSince1970: 1_766_900_000)
        )
    ]

    public static let sampleStdout = """
    Linux app-01.example.com 6.12.8-amd64 #1 SMP PREEMPT_DYNAMIC x86_64 GNU/Linux
     10:42:18 up 42 days, 14:07,  1 user,  load average: 0.18, 0.24, 0.21
    Filesystem      Size  Used Avail Use% Mounted on
    /dev/nvme0n1p2  120G   38G   76G  34% /
    /dev/nvme1n1p1  500G  164G  311G  35% /var/lib/data
    """

    public static let sampleStderr = """
    warning: unit journald-audit.socket is masked
    """

    public static let history: [CommandHistoryEntry] = [
        CommandHistoryEntry(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000201") ?? UUID(),
            host: "app-01.example.com",
            port: 22,
            username: "deploy",
            command: "uname -a && uptime && df -h",
            stdout: sampleStdout + "\n",
            stderr: sampleStderr + "\n",
            exitCode: 0,
            executionTime: 0.342,
            wasTruncated: false,
            timestamp: Date(timeIntervalSince1970: 1_767_000_000)
        ),
        CommandHistoryEntry(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000202") ?? UUID(),
            host: "db-01.example.com",
            port: 2222,
            username: "ops",
            command: "pg_isready -h 127.0.0.1 -p 5432",
            stdout: "127.0.0.1:5432 - accepting connections\n",
            stderr: "",
            exitCode: 0,
            executionTime: 0.118,
            wasTruncated: false,
            timestamp: Date(timeIntervalSince1970: 1_766_998_000)
        ),
        CommandHistoryEntry(
            id: UUID(uuidString: "00000000-0000-4000-8000-000000000203") ?? UUID(),
            host: "198.51.100.10",
            port: 22,
            username: "admin",
            command: "ls /etc/missing-config",
            stdout: "",
            stderr: "ls: cannot access '/etc/missing-config': No such file or directory\n",
            exitCode: 2,
            executionTime: 0.086,
            wasTruncated: false,
            timestamp: Date(timeIntervalSince1970: 1_766_994_000)
        )
    ]

    public static let sampleDiagnosticLogs: [DiagnosticLogEntry] = [
        DiagnosticLogEntry(
            timestamp: Date(timeIntervalSince1970: 1_767_000_000),
            level: .info,
            category: "ssh",
            message: "Demo mode enabled with synthetic RFC 5737 fixtures"
        ),
        DiagnosticLogEntry(
            timestamp: Date(timeIntervalSince1970: 1_767_000_001),
            level: .info,
            category: "trust",
            message: "Loaded 2 synthetic known host fingerprints"
        ),
        DiagnosticLogEntry(
            timestamp: Date(timeIntervalSince1970: 1_767_000_002),
            level: .debug,
            category: "exec",
            message: "Simulated stdout (271 B) and stderr (47 B) captured"
        )
    ]
}
