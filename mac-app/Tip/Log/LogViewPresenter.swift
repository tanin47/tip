import Combine
import Foundation
import OSLog
import SwiftUI

struct LogEntry: Identifiable {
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

    @Published
    private(set) var tipperExecutedInfo: ExternalTipper.TipperExecutedInfo?

    @Published
    var filteredLogMessages: [LogEntry] = []
    private var logMessages: [LogEntry] = [] {
        didSet {
            self.filterLog(for: _filteredLevel)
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

    private var cancellable: Set<AnyCancellable> = []
    private var timer: Timer?
    private var timeMarker = Date()

    init() {
        self.timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            self.updateLog()
        }
        self.timer?.fire()
        RunLoop.main.add(self.timer!, forMode: RunLoop.Mode.default)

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

    func updateLog() {
        loadLogEntries(for: timeMarker)
            .receive(on: RunLoop.main)
            .sink { completion in
                // Do nothing on completion
            } receiveValue: { [weak self] newEntries in
                guard !newEntries.isEmpty else { return }
                guard let self else { return }

                if !newEntries.isEmpty && newEntries.count != logMessages.count {
                    logMessages = newEntries.map { LogEntry(entry: $0) }
                }
            }
            .store(in: &cancellable)
    }

    private func loadLogEntries(for date: Date) -> Future<[OSLogEntryLog], Error> {
        return Future { promise in
            DispatchQueue.global(qos: .default).async {
                do {
                    let logEntries = try self.getLogEntries(for: date)
                    DispatchQueue.main.async {
                        promise(.success(logEntries))
                    }
                } catch {
                    DispatchQueue.main.async {
                        promise(.failure(error))
                    }
                }
            }
        }
    }

    func getLogEntries(for date: Date) throws -> [OSLogEntryLog] {
        let logStore = try OSLogStore(scope: .currentProcessIdentifier)
        let timeAgo = logStore.position(date: date)
        let allEntries = try logStore.getEntries(at: timeAgo)
        return
            allEntries
            .compactMap { $0 as? OSLogEntryLog }
            .filter { $0.subsystem == Bundle.main.bundleIdentifier! }
    }

    private func updateTipperExecutedInfo(_ notification: Notification) {
        guard let info = notification.userInfo?["tipperExecutedInfo"] as? ExternalTipper.TipperExecutedInfo else {
            return
        }

        tipperExecutedInfo = info
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
