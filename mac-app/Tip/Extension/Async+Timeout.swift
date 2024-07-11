import Foundation

func `async`<R>(
    timedoutAfter maxDuration: TimeInterval,
    work: @escaping () async throws -> R
) async throws -> R {
    return try await withThrowingTaskGroup(of: R.self) { group in
        group.addTask {
            return try await work()
        }

        group.addTask {
            try await Task.sleep(nanoseconds: UInt64(maxDuration * 1_000_000_000))
            try Task.checkCancellation()
            // We’ve reached the timeout.
            throw TimedOutError()
        }

        let result = try await group.next()!
        group.cancelAll()
        return result
    }
}

struct TimedOutError: Error, Equatable {}
