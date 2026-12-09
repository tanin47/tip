import Foundation

/// Runs a script outside the app sandbox with NSUserUnixTask and hands over each line it prints on stdout while it
/// runs, so a chat can show a reply as it's written.
///
/// NSUserUnixTask can't stop a script. `cancel()` closes the app's end of the stdout pipe instead, so the script's next
/// write fails (SIGPIPE), which ends most scripts and the agents they run.
final class StreamingScriptRunner: @unchecked Sendable {

    struct Result {
        let stderr: Data
        /// What NSUserUnixTask reported, e.g. when the script exited with a non-zero status.
        let error: Error?
        let cancelled: Bool
    }

    /// How long to wait for the pipes to close after the script has exited.
    static let drainGracePeriod: TimeInterval = 0.5

    private let script: URL
    private let arguments: [String]

    private let stdoutPipe = Pipe()
    private let stderrPipe = Pipe()
    private let lock = NSLock()
    private var stdoutBuffer = Data()
    private var stderrBuffer = Data()
    private var stdoutClosed = false
    private var stderrClosed = false
    private var isCancelled = false
    private var onLine: ((String) -> Void)?

    init(script: URL, arguments: [String]) {
        self.script = script
        self.arguments = arguments
    }

    /// Runs the script and calls `onLine`, on a background thread, for each line it prints on stdout. Returns when the
    /// script exits or `cancel()` is called. Throws when the script can't be started at all.
    func run(onLine: @escaping (String) -> Void) async throws -> Result {
        let task = try NSUserUnixTask(url: script)
        self.onLine = onLine

        task.standardOutput = stdoutPipe.fileHandleForWriting
        task.standardError = stderrPipe.fileHandleForWriting

        stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            self?.readStdout(handle.availableData)
        }
        stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            self?.readStderr(handle.availableData)
        }

        var executionError: Error? = nil
        do {
            try await withTaskCancellationHandler {
                try await task.execute(withArguments: arguments)
            } onCancel: {
                self.cancel()
            }
        } catch {
            executionError = error
        }

        // A background process that the script left behind can keep the pipes open, so don't wait for them for long.
        let deadline = Date().addingTimeInterval(Self.drainGracePeriod)
        while Date() < deadline && !bothClosed() {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
        finish()

        return lock.withLock {
            Result(stderr: stderrBuffer, error: executionError, cancelled: isCancelled)
        }
    }

    func cancel() {
        lock.lock()
        if isCancelled {
            lock.unlock()
            return
        }
        isCancelled = true
        onLine = nil
        lock.unlock()

        stdoutPipe.fileHandleForReading.readabilityHandler = nil
        stderrPipe.fileHandleForReading.readabilityHandler = nil
        try? stdoutPipe.fileHandleForReading.close()
        try? stderrPipe.fileHandleForReading.close()
    }

    private func bothClosed() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return (stdoutClosed && stderrClosed) || isCancelled
    }

    private func readStdout(_ data: Data) {
        var lines: [String] = []
        lock.lock()
        if data.isEmpty {
            stdoutClosed = true
            stdoutPipe.fileHandleForReading.readabilityHandler = nil
        } else {
            stdoutBuffer.append(data)
            while let newline = stdoutBuffer.firstIndex(of: 0x0A) {
                lines.append(String(decoding: stdoutBuffer[stdoutBuffer.startIndex..<newline], as: UTF8.self))
                stdoutBuffer.removeSubrange(stdoutBuffer.startIndex...newline)
            }
        }
        let onLine = self.onLine
        lock.unlock()

        for line in lines {
            onLine?(line)
        }
    }

    private func readStderr(_ data: Data) {
        lock.lock()
        defer { lock.unlock() }
        if data.isEmpty {
            stderrClosed = true
            stderrPipe.fileHandleForReading.readabilityHandler = nil
        } else {
            stderrBuffer.append(data)
        }
    }

    /// Stops reading and hands over the last line if it didn't end with a newline.
    private func finish() {
        stdoutPipe.fileHandleForReading.readabilityHandler = nil
        stderrPipe.fileHandleForReading.readabilityHandler = nil

        lock.lock()
        let rest = stdoutBuffer
        stdoutBuffer = Data()
        let onLine = self.onLine
        self.onLine = nil
        lock.unlock()

        if !rest.isEmpty {
            onLine?(String(decoding: rest, as: UTF8.self))
        }
    }
}
