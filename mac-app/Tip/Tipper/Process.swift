import Foundation

public func runProgram(
    url: URL,
    environment: [String: String]? = nil,
    args: [String]?,
    qualityOfService: QualityOfService? = nil,
    stdOut: @escaping (String) -> Void,
    stdErr: @escaping (String) -> Void
) {
    let process = Process()

    process.executableURL = url

    if let environment = environment {
        process.environment = environment
    }

    process.arguments = args

    if let qualityOfService = qualityOfService {
        process.qualityOfService = qualityOfService
    }

    let group = DispatchGroup()

    var tempStdOutStorage = Data()
    let stdOutPipe = Pipe()
    process.standardOutput = stdOutPipe
    group.enter()
    stdOutPipe.fileHandleForReading.readabilityHandler = { stdOutFileHandle in
        let stdOutPartialData = stdOutFileHandle.availableData
        if stdOutPartialData.isEmpty {  // EOF on stdin
            stdOutPipe.fileHandleForReading.readabilityHandler = nil
            group.leave()
        } else {
            tempStdOutStorage.append(stdOutPartialData)
        }
    }

    var tempStdErrStorage = Data()
    let stdErrPipe = Pipe()
    process.standardError = stdErrPipe
    group.enter()
    stdErrPipe.fileHandleForReading.readabilityHandler = { stdErrFileHandle in
        let stdErrPartialData = stdErrFileHandle.availableData
        if stdErrPartialData.isEmpty {  // EOF on stderr
            stdErrPipe.fileHandleForReading.readabilityHandler = nil
            group.leave()
        } else {
            tempStdErrStorage.append(stdErrPartialData)
        }
    }

    process.standardOutput = stdOutPipe
    process.standardError = stdErrPipe

    process.launch()

    let outputEncoding: String.Encoding = .utf8
    process.terminationHandler = { process in
        group.wait()
        if let stdOutText = String(data: tempStdOutStorage, encoding: outputEncoding) {
            stdOut(stdOutText)
        }
        if let stdErrText = String(data: tempStdErrStorage, encoding: outputEncoding), !stdErrText.isEmpty {
            stdErr(stdErrText)
        }
    }
    process.waitUntilExit()
}
