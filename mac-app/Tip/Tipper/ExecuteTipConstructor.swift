import Foundation
import OSLog

struct ExecuteTipConstructor: TipConstructable {

    internal let input: String
    internal let args: [String]?
    internal let bundleID: String
    internal let configuration: Configuration
    internal let continuous: Bool

    private let path = try! FileManager.default.url(
        for: .applicationScriptsDirectory,
        in: .userDomainMask,
        appropriateFor: nil,
        create: true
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
        guard let binCommand = configuration.details.command else { return [] }

        if continuous {
            guard let file = writeToFile(with: input, command: binCommand) else {
                return [
                    Tip(
                        type: .specialNotice,
                        label:
                            "No permission to write into the script folder, open Settings and give access to the script folder",
                        args: args,
                        specialNoticeCta: .openSettings
                    )
                ]
            }

            do {
                let task = try NSUserUnixTask(url: file)
                let errorPipe = Pipe()
                let outputPipe = Pipe()
                task.standardOutput = outputPipe.fileHandleForWriting
                task.standardError = errorPipe.fileHandleForWriting

                let dispatcher = DispatchGroup()

                var outputData = Data()
                var errorData = Data()

                dispatcher.enter()
                task.execute(withArguments: args) { error in
                    if let error {
                        self.logger.error("Error: unixExecutionError \(error)")
                    }

                    errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                    outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                    #if DEBUG
                        self.logOutputAndError(output: outputData, error: errorData)
                    #endif
                    if ProcessInfo.processInfo.isUITesting {
                        self.logOutputAndError(output: outputData, error: errorData)
                    }
                    dispatcher.leave()
                }

                let result = dispatcher.wait(timeout: .distantFuture)
                switch result {
                case .success:
                    let outputData = String(data: outputData, encoding: .utf8)
                    if let outputData {
                        if outputData.isEmpty {
                            return [Tip(type: .specialNotice, label: "Script has no output", args: args)]
                        } else {
                            return [Tip(type: .text, label: outputData, value: outputData, args: args)]
                        }
                    } else {
                        return []
                    }
                case .timedOut:
                    return [Tip(type: .specialNotice, label: "Script has timedout. Try again later...", args: args)]
                }
            } catch {
                return [Tip(type: .specialNotice, label: "Script has error. \(error)", args: args)]
            }
        } else {
            return [Tip(type: .execute, label: convertIntoTipLabel(for: input), value: input, args: args)]
        }
    }

    private func writeToFile(with content: String, command: String) -> URL? {
        let scriptPath = path
        guard scriptPath.startAccessingSecurityScopedResource() else { return nil }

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
        let file = scriptPath.appendingPathComponent("\(temporaryFilename).script")

        var content = content
        if !content.starts(with: "#!/") {
            content = "#!\(command)\n\n" + content
        }

        if !FileManager.default.createFile(
            atPath: file.path,
            contents: content.data(using: .utf8),
            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o777)]
        ) {
            logger.error("Error: Cannot write file at \(file.absoluteString)")
            return nil
        }

        scriptPath.stopAccessingSecurityScopedResource()
        return file
    }

    private func logOutputAndError(output: Data, error: Data) {
        logger.error("Error: \(String(data: error, encoding: .utf8) ?? "")")
        logger.info("Info: \(String(data: output, encoding: .utf8) ?? "")")
    }
}
