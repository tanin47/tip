import Foundation

extension Process {
    static func openTextEditor(_ path: URL) {
        Process.launchedProcess(
            launchPath: "/usr/bin/open",
            arguments: [
                "-a",
                "TextEdit",
                path.path,
            ]
        )
    }
}
