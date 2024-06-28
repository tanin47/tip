import Foundation
import OSLog

protocol TipConstructable {

    var input: String { get }
    var bundleID: String { get }
    var configuration: Configuration { get }

    func matches() -> Bool
    func createTip() -> [Tip]
}

extension TipConstructable {

    func matches() -> Bool {
        let detail = configuration.details

        switch detail.matches {
        case let .regex(matching):
            let pattern = try! NSRegularExpression(pattern: matching.val)
            return pattern.matches(input)
        case .everyText(_):
            return true
        case let .startWith(matching):
            return input.starts(with: matching.val)
        case let .contains(matching):
            return input.contains(matching.val)
        }
    }

    func convertIntoTipLabel(for input: String, and output: String? = nil) -> String {
        let startingLabel = configuration.details.label

        var str =
            startingLabel
            .replacingOccurrences(of: "{input}", with: input)

        if let output {
            str = str.replacingOccurrences(of: "{output}", with: output)
        }

        return str
    }
}

struct TextTipConstructor: TipConstructable {

    internal let input: String
    internal let bundleID: String
    internal let configuration: Configuration

    init(input: String, bundleID: String, configuration: Configuration) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func createTip() -> [Tip] {
        // Special handling for Unix TimeStamp conversion
        if configuration.id == Configuration.Constants.default1 {
            return configuration.createDefault1Tip(for: input)
        }

        let details = configuration.details
        guard let command = details.command else { return [] }
        let inputNSStr = (input as NSString)
        let output = inputNSStr.value(forKey: command)
        return [
            Tip(
                type: .text,
                label: convertIntoTipLabel(for: input, and: String(describing: output!)),
                value: String(input.count)
            )
        ]
    }
}

struct URLTipConstructor: TipConstructable {

    internal let input: String
    internal let bundleID: String
    internal let configuration: Configuration

    init(input: String, bundleID: String, configuration: Configuration) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func createTip() -> [Tip] {
        guard let command = configuration.details.command else { return [] }
        let output = command.replacingOccurrences(
            of: "{input}",
            with: input.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        )
        return [
            Tip(
                type: .url,
                label: convertIntoTipLabel(for: input, and: output),
                value: output
            )
        ]
    }
}

struct ExecuteTipConstructor: TipConstructable {

    internal let input: String
    internal let args: [String]?
    internal let bundleID: String
    internal let configuration: Configuration
    internal let continuous: Bool

    private let path = try! FileManager.default.url(
        for: .libraryDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: false
    )

    private let logger = Logger(subsystem: "tanin.tip", category: "ExecuteTipConstructor")

    init(input: String, args: [String]?, bundleID: String, configuration: Configuration, continuous: Bool) {
        self.input = input
        self.args = args
        self.bundleID = bundleID
        self.configuration = configuration
        self.continuous = continuous
    }

    func createTip() -> [Tip] {
        guard configuration.details.command != nil else { return [] }

        if continuous {
            guard let file = writeToFile(with: input) else {
                fatalError("Internal error cannot, create write command into file")
            }

            do {
                let dispatcher = DispatchGroup()

                dispatcher.enter()

                var outputData: String?
                var errorData: String?
                runProgram(
                    url: file,
                    args: args,
                    stdOut: { out in
                        outputData = out
                        dispatcher.leave()
                    },
                    stdErr: { err in
                        errorData = err
                        dispatcher.leave()
                    }
                )

                let result = dispatcher.wait(timeout: .distantFuture)
                switch result {
                case .success:
                    if let outputData {
                        if outputData.isEmpty {
                            return [Tip(type: .specialNotice, label: "Script has no output", args: args)]
                        } else {
                            return [Tip(type: .text, label: outputData, value: outputData, args: args)]
                        }
                    } else if let errorData, !errorData.isEmpty {
                        return [Tip(type: .specialNotice, label: errorData, args: args)]
                    } else {
                        return []
                    }
                case .timedOut:
                    return [Tip(type: .specialNotice, label: "Script has timedout. Try again later...", args: args)]
                }
            } catch {
                return [Tip(type: .specialNotice, label: "\(error)")]
            }
        } else {
            return [Tip(type: .execute, label: convertIntoTipLabel(for: input), value: input, args: args)]
        }
    }

    private func writeToFile(with content: String) -> URL? {
        let baseURL = path
        let scriptPath = baseURL.appendingPathComponent("scripts")
        if !FileManager.default.fileExists(atPath: scriptPath.path) {
            do {
                try FileManager.default.createDirectory(
                    atPath: scriptPath.path,
                    withIntermediateDirectories: true,
                    attributes: nil
                )
            } catch {
                print(error.localizedDescription)
            }
        }

        let temporaryFilename = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let file = scriptPath.appendingPathComponent("\(temporaryFilename).sh")

        let attr = [FileAttributeKey.posixPermissions: NSNumber(value: 0o777)]
        if !FileManager.default.createFile(
            atPath: file.path,
            contents: content.data(using: .utf8),
            attributes: attr
        ) {
            logger.error("Error: Cannot write file at \(file.absoluteString)")
            return nil
        }

        return file
    }
}

private enum Formatter {
    static var current: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .long
        formatter.dateStyle = .long
        return formatter
    }()

    static var utc: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .long
        formatter.dateStyle = .long
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        return formatter
    }()
}

extension Configuration {

    func createDefault1Tip(for input: String) -> [Tip] {
        guard let timeInDouble = Double(input) else { return [] }
        let date = Date(timeIntervalSince1970: timeInDouble)
        let valueInCurrent = Formatter.current.string(from: date)
        let valueInUTC = Formatter.utc.string(from: date)
        return [
            Tip(type: .text, label: valueInUTC, value: input, args: nil),
            Tip(type: .text, label: valueInCurrent, value: input, args: nil),
        ]
    }

}
