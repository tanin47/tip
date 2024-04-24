import SwiftUI
import OSLog
import Combine

struct LogView: View {
    @StateObject
    private var presenter: LogViewPresenter = LogViewPresenter()

    private let onHideButtonTapped: (() -> Void)
    private let formatter: DateFormatter = DateFormatter()

    init(onHideButtonTapped: @escaping () -> Void) {
        self.onHideButtonTapped = onHideButtonTapped
        formatter.dateStyle = .short
        formatter.timeStyle = .short
    }

    var body: some View {
        VStack {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack {
                        ForEach(Array(presenter.logMessages.enumerated()), id: \.element.date) { index, item in
                            Text("[\(formatter.string(from: item.date))] \(item.category) [\(item.level.string)] : \(item.composedMessage)")
                                .font(.title3)
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                                .textSelection(.enabled)
                                .id(index)
                                .padding([.all], 4)
                        }
                    }
                    .onReceive(presenter.$logMessages) { items in
                        reader.scrollTo(items.count - 1)
                    }
                }
            }
            .padding()

            Spacer()

            HStack {
                Spacer()

                Button("Update") {
                    presenter.updateLog()
                }

                Button("Clear") {
                    presenter.clearLog()
                }

                Button("Hide") {
                    onHideButtonTapped()
                }
            }
            .padding()
        }
        .frame(width: 800, height: 600)
    }
}

private extension OSLogEntryLog.Level {
    var string: String {
        switch self {
            case .debug: return "Debug"
            case .error: return "Error"
            case .info: return "Info"
            case .notice: return "Notice"
            default:
                return ""
        }
    }
}
