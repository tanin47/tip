import Aptabase
import Foundation
import OSLog

class ExternalTipper: BaseTipper {

    enum Constants {
        static let tipperExecutedNotification = NSNotification.Name("tipperExecutedNotification")
        static let scriptDir: URL = try! FileManager.default.url(
            for: .applicationScriptsDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        static let providerPath: URL = scriptDir.appendingPathComponent("provider.script")
    }

    struct TipperExecutedInfo {
        let cmdPreview: String
        let cmdFile: URL
        let stdoutPreview: String
        let stdoutFile: URL
        let stderrPreview: String
        let stderrFile: URL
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

    override func makeTip(with args: [String]) async -> [Tip] {
        if !FileManager.default.fileExists(atPath: Constants.providerPath.path) {
            logger.error("Error - ProviderNotExistException: \(Constants.providerPath.path) doesn't exist. Do nothing.")
            return []
        }

        if !FileManager.default.isExecutableFile(atPath: Constants.providerPath.path) {
            logger.error("Error - ProviderPermissionDenied: \(Constants.providerPath.path) isn't executable.")
            return [
                Tip.openProgrammableTipsSettings(
                    label: R.string.localizable.tipperExecutionErrorChmodPermission(Constants.providerPath.path),
                    args: args
                )
            ]
        }

        do {
            let data = try await execute(args)
            let tips = try JSONDecoder().decode([Tip].self, from: data)
            Aptabase.shared.trackEvent("tip_external_items", with: ["items": tips.count])
            return tips
        } catch let ExternalTipperError.unixExecutionError(message) {
            Aptabase.shared.trackEvent("tip_external_unix_execution_error")
            logger.error("Error - ProviderInvalid: \(message, privacy: .public)")
            return [
                Tip.openLog(label: R.string.localizable.tipperExecutionErrorUnknown(message), args: args)
            ]
        } catch DecodingError.valueNotFound,
            DecodingError.dataCorrupted,
            DecodingError.typeMismatch,
            DecodingError.keyNotFound
        {
            Aptabase.shared.trackEvent("tip_external_malformed_json_error")
            logger.error("Malformed JSON")
            return [
                Tip.openLog(label: R.string.localizable.tipperExecutionErrorMalformed(), args: args)
            ]
        } catch {
            Aptabase.shared.trackEvent("tip_external_generic_error")
            logger.error("Error - Generic Error: \(error.localizedDescription, privacy: .public)")
            return [
                Tip.openLog(
                    label: R.string.localizable.tipperExecutionErrorUnknown(error.localizedDescription),
                    args: args
                )
            ]
        }
    }

    private func execute(_ args: [String]) async throws -> Data {
        do {
            logger.info("Run: \(Constants.providerPath.path, privacy: .public) with args: \(args, privacy: .public)")

            let result = try await ScriptRunner.run(Constants.providerPath, arguments: args)
            let outputData = result.stdout
            let errorData = result.stderr

            let cmd = "\(Constants.providerPath.path) \(args.map { a in "\"\(a)\"" }.joined(separator: " "))"
            try! cmd.write(to: cmdFile, atomically: false, encoding: .utf8)

            let stdout = String(decoding: outputData, as: UTF8.self)
            try! stdout.write(to: stdoutFile, atomically: false, encoding: .utf8)

            let stderr = String(decoding: errorData, as: UTF8.self)
            try! stderr.write(to: stderrFile, atomically: false, encoding: .utf8)

            logger.info("stdout: \(stdout, privacy: .public)")
            logger.info("stderr: \(stderr, privacy: .public)")

            NotificationCenter.default.post(
                name: Constants.tipperExecutedNotification,
                object: nil,
                userInfo: [
                    "tipperExecutedInfo": TipperExecutedInfo(
                        cmdPreview: String(cmd.prefix(500)),
                        cmdFile: cmdFile,
                        stdoutPreview: String(stdout.prefix(500)),
                        stdoutFile: stdoutFile,
                        stderrPreview: String(stderr.prefix(500)),
                        stderrFile: stderrFile
                    )
                ]
            )

            if let error = result.error {
                throw error
            }

            if outputData.isEmpty {
                throw ExternalTipperError.unixExecutionError("Output Data is empty")
            } else {
                return outputData
            }
        } catch {
            throw ExternalTipperError.unixExecutionError(error.localizedDescription)
        }
    }
}
