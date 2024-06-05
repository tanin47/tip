import Foundation
import OSLog

class ExternalTipper: BaseTipper {

    enum ExternalTipperError: Error {
        case fileDoesntExist
        case permissionDenied
        case unixExecutionError(_ messsage: String)
        case unixExecutionTimedout
    }

    private let providerPath: String
    private let log = Logger(subsystem: "tanin.tip", category: "ExternalTipper")

    init(providerPath: String) {
        self.providerPath = providerPath
    }

    override func makeTip(_ args: [String]) -> [Tip] {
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
                        type: .info,
                        label: "No tips. You can add tips through your provider script. Click to see the instruction.",
                        infoAction: .openProviderInstruction
                    )
                ]
            }
        } catch ExternalTipperError.fileDoesntExist {
            log.error("Error - ProviderNotExistException: \(self.providerPath) doesn't exist.")
            return [
                Tip(
                    type: .info,
                    label:
                        "\(self.providerPath) doesn't exist. Please make a provider script. Click to see instruction.",
                    infoAction: .openProviderInstruction
                )
            ]
        } catch ExternalTipperError.permissionDenied {
            log.error("Error - ProviderPermissionDenied: \(self.providerPath) isn't executable.")
            return [
                Tip(
                    type: .info,
                    label: "\(self.providerPath) isn't executable. Please chmod 755.",
                    infoAction: .none
                )
            ]
        } catch let ExternalTipperError.unixExecutionError(message) {
            log.error("Error - ProviderInvalid: \(message)")
            return [
                Tip(
                    type: .info,
                    label: "Error occurred. Click to see logs in Console. You'll need to set the filter Process=Tip.",
                    infoAction: .openConsole
                )
            ]
        } catch DecodingError.valueNotFound,
            DecodingError.dataCorrupted,
            DecodingError.typeMismatch,
            DecodingError.keyNotFound
        {
            log.error("Malformed JSON")
            return [
                Tip(
                    type: .info,
                    label:
                        "Malformed JSON returned from provider. Click to see logs in Console. You'll need to set the filter Process=Tip.",
                    infoAction: .openConsole
                )
            ]
        } catch ExternalTipperError.unixExecutionTimedout {
            log.error("Error - ProviderExecutionTimedout")
            return [
                Tip(
                    type: .info,
                    label: "Error occurred. Click to see logs in Console. You'll need to set the filter Process=Tip.",
                    infoAction: .openConsole
                )
            ]
        } catch {
            log.error("Error - Generic Error: \(error.localizedDescription)")
            return [
                Tip(
                    type: .info,
                    label: "Error occurred. Click to see logs in Console. You'll need to set the filter Process=Tip.",
                    infoAction: .openConsole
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

            log.info("Run: \(task.scriptURL.path) with args: \(args)")
            let dispatcher = DispatchGroup()

            var outputData = Data()
            var errorData = Data()

            dispatcher.enter()
            task.execute(withArguments: args) { error in
                if let error {
                    self.log.error("Error: unixExecutionError \(error)")
                }

                errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                #if DEBUG
                    self.logOutAndError(output: outputData, error: errorData)
                #endif
                if ProcessInfo.processInfo.isUITesting {
                    self.logOutAndError(output: outputData, error: errorData)
                }
                dispatcher.leave()
            }

            let result = dispatcher.wait(timeout: .distantFuture)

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

    func logOutAndError(output: Data, error: Data) {
        log.error("Error: \(String(data: error, encoding: .utf8) ?? "")")
        log.info("Info: \(String(data: output, encoding: .utf8) ?? "")")
    }
}
