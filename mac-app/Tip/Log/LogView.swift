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

                Picker(selection: presenter.filteredLevel, label: Text(R.string.localizable.logType())) {
                    Text(R.string.localizable.logTypeAll()).tag(OSLogEntryLog.Level.undefined)
                    Text(R.string.localizable.logTypeDebug()).tag(OSLogEntryLog.Level.debug)
                    Text(R.string.localizable.logTypeInfo()).tag(OSLogEntryLog.Level.info)
                    Text(R.string.localizable.logTypeError()).tag(OSLogEntryLog.Level.error)
                }
                .pickerStyle(.radioGroup)
                .horizontalRadioGroupLayout()
                .padding()

                Button(R.string.localizable.logActionUpdate()) {
                    presenter.updateLog()
                }

                Button(R.string.localizable.logActionClear()) {
                    presenter.clearLog()
                }

                Button(R.string.localizable.logActionHide()) {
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
