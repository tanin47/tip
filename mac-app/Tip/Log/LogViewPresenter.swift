import Foundation
import Combine
import OSLog

class LogViewPresenter : ObservableObject {

    @Published
    var logMessages: [OSLogEntryLog] = []

    private var cancellable: Set<AnyCancellable> = []

    private var timer: Timer?

    init() {
        self.timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            self.updateLog()
        }
        self.timer?.fire()
        RunLoop.main.add(self.timer!, forMode: RunLoop.Mode.default)
    }

    func clearLog() {
        logMessages = []
    }

    func updateLog() {
        loadLogEntries()
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // Do nothing on completion
            } receiveValue: { values in
                if self.logMessages.count != values.count {
                    self.logMessages = values
                }
            }
            .store(in: &cancellable)
    }

    private func loadLogEntries() -> Future<[OSLogEntryLog], Error> {
        return Future { promise in
            DispatchQueue.global(qos: .default).async {
                do {
                    let logEntries = try self.getLogEntries()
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

    func getLogEntries() throws -> [OSLogEntryLog] {
        let logStore = try OSLogStore(scope: .currentProcessIdentifier)
        let oneHourAgo = logStore.position(date: Date().addingTimeInterval(-300))
        let allEntries = try logStore.getEntries(at: oneHourAgo)

        // FB8518539: Using NSPredicate to filter the subsystem doesn't seem to work.
        return allEntries
            .compactMap { $0 as? OSLogEntryLog }
            .filter { $0.subsystem == "tanin.tip" }
    }
}
