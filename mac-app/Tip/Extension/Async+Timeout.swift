import Foundation

/// Runs `work` and returns its result, or throws `TimedOutError` once `maxDuration` has passed.
///
/// This returns as soon as the timeout fires, even when `work` can't be cancelled and is still running, e.g. while it
/// waits for a script to exit. `work` then finishes in the background and its result is dropped.
///
/// If the calling task is cancelled, this throws `CancellationError` right away.
func `async`<R>(
    timedoutAfter maxDuration: TimeInterval,
    work: @escaping () async throws -> R
) async throws -> R {
    let race = Race<R>()

    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
            race.start(continuation)

            race.add(
                Task {
                    do {
                        race.finish(.success(try await work()))
                    } catch {
                        race.finish(.failure(error))
                    }
                }
            )

            race.add(
                Task {
                    // When the race is already over, this task is cancelled, the sleep ends early, and
                    // finishing again does nothing.
                    try? await Task.sleep(nanoseconds: UInt64(maxDuration * 1_000_000_000))
                    race.finish(.failure(TimedOutError()))
                }
            )
        }
    } onCancel: {
        race.finish(.failure(CancellationError()))
    }
}

struct TimedOutError: Error, Equatable {}

/// Resumes a continuation with the first result it's given and cancels the tasks that are still competing.
private final class Race<R>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<R, Error>?
    private var result: Result<R, Error>?
    private var tasks: [Task<Void, Never>] = []

    func start(_ continuation: CheckedContinuation<R, Error>) {
        lock.lock()
        if let result {
            lock.unlock()
            continuation.resume(with: result)
            return
        }
        self.continuation = continuation
        lock.unlock()
    }

    func add(_ task: Task<Void, Never>) {
        lock.lock()
        let isFinished = result != nil
        if !isFinished {
            tasks.append(task)
        }
        lock.unlock()

        if isFinished {
            task.cancel()
        }
    }

    func finish(_ result: Result<R, Error>) {
        lock.lock()
        guard self.result == nil else {
            lock.unlock()
            return
        }
        self.result = result
        let continuation = self.continuation
        let tasks = self.tasks
        self.continuation = nil
        self.tasks = []
        lock.unlock()

        continuation?.resume(with: result)
        for task in tasks {
            task.cancel()
        }
    }
}
