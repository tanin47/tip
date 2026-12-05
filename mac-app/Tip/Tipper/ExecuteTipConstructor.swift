import Foundation
import OSLog

struct ExecuteTipConstructor: TipConstructable {

    enum Constants {
        static let bashExecutable = "/bin/bash"
    }

    internal let input: String
    internal let args: [String]?
    internal let bundleID: String
    internal let configuration: Configuration
    internal let continuous: Bool

    private let logger = Logger(subsystem: "tanin.tip", category: "ExecuteTipConstructor")

    init(input: String, args: [String]?, bundleID: String, configuration: Configuration, continuous: Bool) {
        self.input = input
        self.args = args
        self.bundleID = bundleID
        self.configuration = configuration
        self.continuous = continuous
    }

    func createTip() async -> [Tip] {
        guard let command = configuration.details.command else { return [] }

        let content = command.replacingOccurrences(
            of: "{input}",
            with: input
        )

        if continuous {
            guard let file = writeToFile(with: content, by: Constants.bashExecutable) else {
                return [
                    Tip.openSettings(
                        label: R.string.localizable.tipperNoPermission(),
                        value: configuration.id,
                        args: args
                    )
                ]
            }

            defer {
                try? FileManager.default.removeItem(at: file)
            }

            do {
                let result = try await ScriptRunner.run(file, arguments: args ?? [])
                if let error = result.error {
                    logger.error("Error: unixExecutionError \(error)")
                }

                #if DEBUG
                    logOutputAndError(output: result.stdout, error: result.stderr)
                #endif
                if ProcessInfo.processInfo.isUITesting {
                    logOutputAndError(output: result.stdout, error: result.stderr)
                }

                let outputData = String(decoding: result.stdout, as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                if outputData.isEmpty {
                    return [Tip(type: .text, label: "<empty>", value: "<empty>")]
                }

                let truncatedOutputData =
                    if outputData.count >= 200 {
                        "\(String(outputData.prefix(197)))..."
                    } else {
                        outputData
                    }

                return [Tip(type: .text, label: truncatedOutputData, value: outputData)]
            } catch {
                return [
                    Tip.openLog(
                        label: R.string.localizable.tipperExecutionErrorUnknown(error.localizedDescription)
                    )
                ]
            }
        } else {
            // Show the tip's name, not the command. The command only runs once the row is chosen.
            let label = configuration.name.replacingOccurrences(of: "{input}", with: input)
            return [Tip(type: .execute, label: label, value: input, args: args)]
        }
    }

    private func writeToFile(with content: String, by executable: String) -> URL? {
        let scriptPath = ExternalTipper.Constants.scriptDir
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
            content = "#!\(executable)\n\n" + content
        }

        if !FileManager.default.createFile(
            atPath: file.path,
            contents: content.data(using: .utf8),
            attributes: [FileAttributeKey.posixPermissions: NSNumber(value: 0o777)]
        ) {
            logger.error("Error: Cannot write file at \(file.path)")
            return nil
        }

        scriptPath.stopAccessingSecurityScopedResource()
        return file
    }

    private func logOutputAndError(output: Data, error: Data) {
        logger.error("Error: \(String(decoding: error, as: UTF8.self))")
        logger.info("Info: \(String(decoding: output, as: UTF8.self))")
    }
}
