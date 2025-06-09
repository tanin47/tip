import OSLog
import RswiftResources
import SwiftUI

struct LogView: View {

    @ObservedObject
    private var presenter: LogViewPresenter = LogViewPresenter()

    private let formatter: DateFormatter = DateFormatter()

    init() {
        formatter.dateFormat = "HH:mm:ss.SSS"
    }

    var body: some View {
        VStack {
            VStack(alignment: .leading, spacing: 8) {
                Text(R.string.localizable.logExecutionTitle)
                    .font(.title)

                if let info = presenter.tipperExecutedInfo {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(R.string.localizable.logExecutionCommand())
                            .bold()
                            .frame(width: 120, alignment: .trailing)
                        Text(info.cmdPreview)
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(2)

                        Button(R.string.localizable.logExecutionViewfull()) {
                            Process.openTextEditor(info.cmdFile)
                        }
                        .controlSize(.small)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("Standard output:")
                            .bold()
                            .frame(width: 120, alignment: .trailing)

                        let s = info.stdoutPreview
                        let textView =
                            if s.isEmpty {
                                Text(R.string.localizable.logExecutionEmpty())
                                    .italic()
                                    .foregroundColor(.gray)
                            } else {
                                Text(s)
                            }

                        textView
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(2)

                        Button(R.string.localizable.logExecutionViewfull()) {
                            Process.openTextEditor(info.stdoutFile)
                        }
                        .controlSize(.small)
                        .disabled(s.isEmpty)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("Standard error:")
                            .bold()
                            .frame(width: 120, alignment: .trailing)

                        let s = info.stderrPreview
                        let textView =
                            if s.isEmpty {
                                Text(R.string.localizable.logExecutionEmpty())
                                    .italic()
                                    .foregroundColor(.gray)
                            } else {
                                Text(s)
                            }

                        textView
                            .font(.system(size: 11, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineLimit(2)

                        Button(R.string.localizable.logExecutionViewfull()) {
                            Process.openTextEditor(info.stderrFile)
                        }
                        .controlSize(.small)
                        .disabled(s.isEmpty)
                    }
                } else {
                    Text(R.string.localizable.logExecutionNoLog())
                        .font(.body)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .border(.gray)

            VStack(alignment: .leading, spacing: 8) {
                Text(R.string.localizable.logTitle())
                    .font(.title)

                ScrollViewReader { reader in
                    ScrollView {
                        LazyVStack {
                            if presenter.filteredLogMessages.count == 0 {
                                Text(R.string.localizable.logNoLog())
                                    .italic()
                                    .padding()
                                    .foregroundColor(.black)
                                    .frame(maxWidth: .infinity)
                            } else {
                                ForEach(Array(presenter.filteredLogMessages.enumerated()), id: \.offset) { idx, item in
                                    let log = item.entry
                                    Text("**\(formatter.string(from: log.date)):** \(log.composedMessage)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.black)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .textSelection(.enabled)
                                        .id(idx)
                                }
                            }
                        }
                    }
                    .onReceive(presenter.logMessageDidChanged) { _ in
                        reader.scrollTo(presenter.filteredLogMessages.endIndex, anchor: .center)
                    }
                    .padding([.all], 1)
                }
                .background(.gray)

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

                    Button(R.string.localizable.logActionUpdate()) {
                        presenter.updateLog()
                    }

                    Button(R.string.localizable.logActionClear()) {
                        presenter.clearLog()
                    }
                }
            }
            .padding()
            .border(.gray)
        }
        .frame(width: 800, height: 600)
        .padding()
        .onAppear {
            presenter.startTimer()
        }
        .onDisappear {
            presenter.stopTimer()
        }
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
