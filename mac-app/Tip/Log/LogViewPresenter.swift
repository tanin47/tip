import Combine
import Foundation
import OSLog
import SwiftUI

struct LogEntry: Identifiable, Equatable {
    let id: UUID = UUID()

    let entry: OSLogEntryLog

    var level: OSLogEntryLog.Level {
        return entry.level
    }

    var message: String {
        return entry.composedMessage
    }
}

class LogViewPresenter: ObservableObject {

    static private let predicate = NSPredicate(format: "subsystem BEGINSWITH \"tanin.tip\"")

    @Published
    private(set) var tipperExecutedInfo: ExternalTipper.TipperExecutedInfo?

    let logMessageDidChanged: CurrentValueSubject<Void, Never> = CurrentValueSubject(())

    @Published
    var filteredLogMessages: [LogEntry] = []
    private var logMessages: [LogEntry] = [] {
        didSet {
            self.filterLog(for: _filteredLevel)
            logMessageDidChanged.send(())
        }
    }

    private var _filteredLevel: OSLogEntryLog.Level = .undefined
    var filteredLevel: Binding<OSLogEntryLog.Level> {
        Binding(
            get: {
                self._filteredLevel
            },
            set: { value in
                if value.rawValue != self._filteredLevel.rawValue {
                    self.filterLog(for: value)
                }
                self._filteredLevel = value
            }
        )
    }

    private var timer: Timer?
    private var task: Task<Void, Error>?
    private var timeMarker = Date()

    init() {
        let timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.updateLog()
        }

        timer.fire()
        RunLoop.current.add(timer, forMode: .common)
        self.timer = timer

        NotificationCenter.default.addObserver(
            forName: ExternalTipper.Constants.TipperExecutedNotification,
            object: nil,
            queue: OperationQueue.main,
            using: { notification in
                self.updateTipperExecutedInfo(notification)
            }
        )
    }

    func filterLog(for level: OSLogEntryLog.Level) {
        if level == .undefined {
            filteredLogMessages = logMessages
        } else {
            filteredLogMessages = logMessages.filter { $0.level == level }
        }
    }

    func clearLog() {
        logMessages = []
        filteredLogMessages = []
    }

    func startTimer() {
        if timer == nil {
            let timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                self?.updateLog()
            }

            timer.fire()
            RunLoop.current.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    func updateLog() {
        if let task {
            task.cancel()
        }

        task = Task {
            if Task.isCancelled { return }
            let newEntries = try await getLogEntries(for: timeMarker)
            await MainActor.run {
                guard !newEntries.isEmpty else { return }

                if !newEntries.isEmpty && newEntries.count != logMessages.count {
                    logMessages = newEntries.map { LogEntry(entry: $0) }
                }

                timeMarker = Date()
            }
        }
    }

    private func getLogEntries(for date: Date) async throws -> [OSLogEntryLog] {
        let logStore = try OSLogStore(scope: .currentProcessIdentifier)
        let timeAgo = logStore.position(date: date)
        let allEntries = try logStore.getEntries(at: timeAgo, matching: LogViewPresenter.predicate)
        return allEntries.compactMap { $0 as? OSLogEntryLog }
    }

    private func updateTipperExecutedInfo(_ notification: Notification) {
        guard let info = notification.userInfo?["tipperExecutedInfo"] as? ExternalTipper.TipperExecutedInfo else {
            return
        }

        tipperExecutedInfo = info
    }

    deinit {
        timer = nil
        NotificationCenter.default.removeObserver(self)
    }
}
