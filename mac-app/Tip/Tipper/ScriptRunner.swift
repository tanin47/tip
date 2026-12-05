import Foundation

/// Runs a script outside the app sandbox with NSUserUnixTask and collects what it prints.
///
/// stdout and stderr are read while the script runs. Otherwise a script that prints more than a pipe holds (about
/// 64 KB) would block on writing and never exit.
///
/// When the script exits, `run` returns what has been read so far. It waits only briefly for the pipes to close, so a
/// background process that the script left behind, and that still holds the pipes open, doesn't hold up the result.
///
/// NSUserUnixTask has no way to stop a script, so `run` returns only when the script exits. Wrap the call in
/// `async(timedoutAfter:)` to stop waiting for it.
enum ScriptRunner {

    struct Result {
        let stdout: Data
        let stderr: Data
        /// What NSUserUnixTask reported, e.g. when the script exited with a non-zero status.
        let error: Error?
    }

    /// How long to wait for the pipes to close after the script has exited.
    static let drainGracePeriod: TimeInterval = 0.5

    /// Throws when the script can't be started at all.
    static func run(_ script: URL, arguments: [String]) async throws -> Result {
        let task = try NSUserUnixTask(url: script)

        let stdout = PipeReader()
        let stderr = PipeReader()
        task.standardOutput = stdout.fileHandleForWriting
        task.standardError = stderr.fileHandleForWriting
        stdout.start()
        stderr.start()

        var executionError: Error? = nil
        do {
            try await task.execute(withArguments: arguments)
        } catch {
            executionError = error
        }

        await PipeReader.waitUntilClosed([stdout, stderr], timeout: drainGracePeriod)

        return Result(stdout: stdout.data, stderr: stderr.data, error: executionError)
    }
}

/// Reads everything written to a pipe on its own thread, as it arrives.
private final class PipeReader: @unchecked Sendable {
    private let pipe = Pipe()
    private let lock = NSLock()
    private var buffer = Data()
    private let closed = DispatchSemaphore(value: 0)

    var fileHandleForWriting: FileHandle {
        return pipe.fileHandleForWriting
    }

    /// What has been read so far.
    var data: Data {
        lock.lock()
        defer { lock.unlock() }
        return buffer
    }

    func start() {
        // The thread keeps this reader, and so the pipe, alive until every writer has closed its end.
        Thread.detachNewThread { [self] in
            let fd = pipe.fileHandleForReading.fileDescriptor
            var chunk = [UInt8](repeating: 0, count: 65536)

            while true {
                let count = read(fd, &chunk, chunk.count)
                if count > 0 {
                    lock.lock()
                    buffer.append(chunk, count: count)
                    lock.unlock()
                } else if count == 0 || errno != EINTR {
                    break
                }
            }

            closed.signal()
        }
    }

    /// Returns when every pipe is closed, or after `timeout`, whichever comes first.
    static func waitUntilClosed(_ readers: [PipeReader], timeout: TimeInterval) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let deadline = DispatchTime.now() + timeout
                for reader in readers {
                    _ = reader.closed.wait(timeout: deadline)
                }
                continuation.resume()
            }
        }
    }
}
