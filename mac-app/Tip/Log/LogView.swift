import Combine
import OSLog
import SwiftUI

struct LogView: View {
    @Namespace
    private var bottomId

    @ObservedObject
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
                        ForEach(presenter.filteredLogMessages) { item in
                            let log = item.entry
                            Text(
                                "[\(formatter.string(from: log.date))] \(log.category) [\(log.level.string)] : \(log.composedMessage)"
                            )
                            .font(.title3)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .foregroundColor(.black)
                            .padding([.all], 4)
                        }
                    }
                    Divider()
                        .foregroundColor(.clear)
                        .id(bottomId)
                }
                .onReceive(presenter.$filteredLogMessages) { items in
                    reader.scrollTo(bottomId)
                }
                .background(.white)
                .border(.gray)
            }
            .padding()

            Spacer()

            HStack {
                Spacer()

                Picker(selection: presenter.filteredLevel, label: Text("Log Type: ")) {
                    Text("All").tag(OSLogEntryLog.Level.undefined)
                    Text("Debug").tag(OSLogEntryLog.Level.debug)
                    Text("Info").tag(OSLogEntryLog.Level.info)
                    Text("Error").tag(OSLogEntryLog.Level.error)
                }
                .pickerStyle(.radioGroup)
                .horizontalRadioGroupLayout()
                .padding()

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

extension OSLogEntryLog.Level {
    fileprivate var string: String {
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
