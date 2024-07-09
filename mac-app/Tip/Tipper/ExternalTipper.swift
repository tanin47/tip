import Foundation
import OSLog

class ExternalTipper: BaseTipper {

    enum Constants {
        static let TipperExecutedNotification = NSNotification.Name("tipperExecutedNotification")
        static let ScriptDir: URL = try! FileManager.default.url(
            for: .applicationScriptsDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        static let ProviderPath: URL = ScriptDir.appendingPathComponent("provider.script")
    }

    struct TipperExecutedInfo {
        let cmdPreview: String
        let cmdFile: URL
        let stdoutPreview: String
        let stdoutFile: URL
        let stderrPreview: String
        let stderrFile: URL
        let result: DispatchTimeoutResult
    }

    enum ExternalTipperError: Error {
        case permissionDenied
        case unixExecutionError(_ messsage: String)
        case unixExecutionTimedout
    }

    private let logger = Logger(subsystem: "tanin.tip", category: "ExternalTipper")

    private lazy var supportDir = {
        try! FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
    }()
    private lazy var cmdFile = supportDir.appendingPathComponent("cmd.txt")
    private lazy var stdoutFile = supportDir.appendingPathComponent("stdout.txt")
    private lazy var stderrFile = supportDir.appendingPathComponent("stderr.txt")

    override func makeTip(with args: [String]) -> [Tip] {
        if !FileManager.default.fileExists(atPath: Constants.ProviderPath.path) {
            logger.error("Error - ProviderNotExistException: \(Constants.ProviderPath.path) doesn't exist. Do nothing.")
            return []
        }

        if !FileManager.default.isExecutableFile(atPath: Constants.ProviderPath.path) {
            logger.error("Error - ProviderPermissionDenied: \(Constants.ProviderPath.path) isn't executable.")
            return [
                Tip(
                    type: .specialNotice,
                    label: "\(Constants.ProviderPath.path) isn't executable. Please chmod 755.",
                    specialNoticeCta: .openSettings
                )
            ]
        }

        do {
            let data = try execute(args)!
            let tips = try JSONDecoder().decode([Tip].self, from: data)

            return tips
        } catch let ExternalTipperError.unixExecutionError(message) {
            logger.error("Error - ProviderInvalid: \(message, privacy: .public)")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Error occurred. Open Log to debug.",
                    specialNoticeCta: .openLog
                )
            ]
        } catch DecodingError.valueNotFound,
            DecodingError.dataCorrupted,
            DecodingError.typeMismatch,
            DecodingError.keyNotFound
        {
            logger.error("Malformed JSON")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Malformed JSON returned from the provider script. Open Log to debug.",
                    specialNoticeCta: .openLog
                )
            ]
        } catch ExternalTipperError.unixExecutionTimedout {
            logger.error("Error - ProviderExecutionTimedout")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Timeout occurred. Open Log to debug.",
                    specialNoticeCta: .openLog
                )
            ]
        } catch {
            logger.error("Error - Generic Error: \(error.localizedDescription, privacy: .public)")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Unknown error occurred. Open Log to debug.",
                    specialNoticeCta: .openLog
                )
            ]
        }
    }

    private func execute(_ args: [String]) throws -> Data? {
        do {
            let task = try NSUserUnixTask(url: URL(fileURLWithPath: Constants.ProviderPath.path))
            let errorPipe = Pipe()
            let outputPipe = Pipe()
            task.standardOutput = outputPipe.fileHandleForWriting
            task.standardError = errorPipe.fileHandleForWriting

            logger.info("Run: \(task.scriptURL.path, privacy: .public) with args: \(args, privacy: .public)")
            let dispatcher = DispatchGroup()

            var outputData = Data()
            var errorData = Data()

            dispatcher.enter()
            task.execute(withArguments: args) { error in
                if let error {
                    self.logger.error("Error: unixExecutionError \(error, privacy: .public)")
                }

                errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                dispatcher.leave()
            }

            let result = dispatcher.wait(timeout: .distantFuture)

            let cmd = "\(Constants.ProviderPath.path) \(args.map { a in "\"\(a)\"" }.joined(separator: " "))"
            try! cmd.write(to: cmdFile, atomically: true, encoding: .utf8)

            let stdout = String(data: outputData, encoding: .utf8)!
            try! stdout.write(to: stdoutFile, atomically: true, encoding: .utf8)

            let stderr = String(data: errorData, encoding: .utf8)!
            try! stderr.write(to: stderrFile, atomically: true, encoding: .utf8)

            #if DEBUG
                logger.info("stdout: \(stdout, privacy: .public)")
                logger.info("stderr: \(stderr, privacy: .public)")
            #endif

            NotificationCenter.default.post(
                name: Constants.TipperExecutedNotification,
                object: nil,
                userInfo: [
                    "tipperExecutedInfo": TipperExecutedInfo(
                        cmdPreview: String(cmd.prefix(500)),
                        cmdFile: cmdFile,
                        stdoutPreview: String(stdout.prefix(500)),
                        stdoutFile: stdoutFile,
                        stderrPreview: String(stderr.prefix(500)),
                        stderrFile: stderrFile,
                        result: result
                    )
                ]
            )

            switch result {
            case .success:
                if outputData.isEmpty {
                    throw ExternalTipperError.unixExecutionError("output Data is empty")
                } else {
                    return outputData
                }
            case .timedOut:
                throw ExternalTipperError.unixExecutionTimedout
            }
        } catch {
            throw ExternalTipperError.unixExecutionError(error.localizedDescription)
        }
    }
}
