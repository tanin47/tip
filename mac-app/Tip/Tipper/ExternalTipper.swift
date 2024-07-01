import Foundation
import OSLog

class ExternalTipper: BaseTipper {

    enum Constants {
        static let TipperExecutedNotification = NSNotification.Name("tipperExecutedNotification")
    }

    struct TipperExecutedInfo {
        let executable: String
        let args: [String]
        let result: DispatchTimeoutResult
        let stdout: Data
        let stderr: Data
    }

    enum ExternalTipperError: Error {
        case fileDoesntExist
        case permissionDenied
        case unixExecutionError(_ messsage: String)
        case unixExecutionTimedout
    }

    private let providerPath: String
    private let logger = Logger(subsystem: "tanin.tip", category: "ExternalTipper")

    init(providerPath: String) {
        self.providerPath = providerPath
    }

    override func makeTip(with args: [String]) -> [Tip] {
        do {
            if !FileManager.default.fileExists(atPath: providerPath) {
                throw ExternalTipperError.fileDoesntExist
            }

            if !FileManager.default.isExecutableFile(atPath: providerPath) {
                throw ExternalTipperError.permissionDenied
            }

            let tips: [Tip]
            if let data = try execute(args) {
                tips = try JSONDecoder().decode([Tip].self, from: data)
            } else {
                tips = []
            }

            if !tips.isEmpty {
                return tips
            } else if self.continuous && tips.isEmpty {
                return []
            } else {
                return [
                    Tip(
                        type: .specialNotice,
                        label:
                            "No tips. You can customize your tips in Settings.",
                        specialNoticeCta: .openSettings
                    )
                ]
            }
        } catch ExternalTipperError.fileDoesntExist {
            logger.error("Error - ProviderNotExistException: \(self.providerPath) doesn't exist. Do nothing.")
            return []
        } catch ExternalTipperError.permissionDenied {
            logger.error("Error - ProviderPermissionDenied: \(self.providerPath) isn't executable.")
            return [
                Tip(
                    type: .specialNotice,
                    label: "\(self.providerPath) isn't executable. Please chmod 755.",
                    specialNoticeCta: .openSettings
                )
            ]
        } catch let ExternalTipperError.unixExecutionError(message) {
            logger.error("Error - ProviderInvalid: \(message)")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Error occurred. Open Settings to see the latest execution info.",
                    specialNoticeCta: .openSettings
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
                        "Malformed JSON returned from the provider script. Open Settings to see the output of the latest execution.",
                    specialNoticeCta: .openSettings
                )
            ]
        } catch ExternalTipperError.unixExecutionTimedout {
            logger.error("Error - ProviderExecutionTimedout")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Timeout occurred. Open Settings for the debug instruction.",
                    specialNoticeCta: .openSettings
                )
            ]
        } catch {
            logger.error("Error - Generic Error: \(error.localizedDescription)")
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "Unknown error occurred. Open Settings for the debug instruction.",
                    specialNoticeCta: .openSettings
                )
            ]
        }
    }

    private func execute(_ args: [String]) throws -> Data? {
        do {
            let task = try NSUserUnixTask(url: URL(fileURLWithPath: providerPath))
            let errorPipe = Pipe()
            let outputPipe = Pipe()
            task.standardOutput = outputPipe.fileHandleForWriting
            task.standardError = errorPipe.fileHandleForWriting

            logger.info("Run: \(task.scriptURL.path) with args: \(args)")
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

            NotificationCenter.default.post(
                name: Constants.TipperExecutedNotification,
                object: nil,
                userInfo: [
                    "tipperExecutedInfo": TipperExecutedInfo(
                        executable: providerPath,
                        args: args,
                        result: result,
                        stdout: outputData,
                        stderr: errorData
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

    private func logOutputAndError(output: Data, error: Data) {
        logger.error("Error: \(String(data: error, encoding: .utf8) ?? "")")
        logger.info("Info: \(String(data: output, encoding: .utf8) ?? "")")
    }
}
