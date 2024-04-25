import Combine
import Foundation
import OSLog
import SwiftUI

class LogViewPresenter: ObservableObject {

    @Published
    var filteredLogMessages: [OSLogEntryLog] = []
    private var logMessages: [OSLogEntryLog] = []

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
        self.timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            self.updateLog()
        }
        self.timer?.fire()
        RunLoop.main.add(self.timer!, forMode: RunLoop.Mode.default)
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
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // Do nothing on completion
            } receiveValue: { newEntries in
                guard !newEntries.isEmpty else { return }

                if self.logMessages.isEmpty {
                    self.logMessages = newEntries
                    self.filterLog(for: self._filteredLevel)
                    self.timeMarker = Date()
                } else {
                    guard let lastShownDate = self.logMessages.last?.date else { return }
                    var updated = false
                    for entry in newEntries {
                        if lastShownDate < entry.date {
                            self.logMessages.append(entry)
                            self.timeMarker = Date()
                            updated = true
                        }
                    }

                    if updated {
                        self.filterLog(for: self._filteredLevel)
                    }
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
        // FB8518539: Using NSPredicate to filter the subsystem doesn't seem to work.
        return
            allEntries
            .compactMap { $0 as? OSLogEntryLog }
            .filter { $0.subsystem == "tanin.tip" }
    }
}
