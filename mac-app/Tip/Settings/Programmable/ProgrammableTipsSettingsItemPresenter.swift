import Foundation
import SwiftUI

class ProgrammableTipsSettingsItemPresenter: ObservableObject {

    @Published
    private(set) var scriptingFileState: ScriptingFileState = .unknown

    enum ScriptingFileState {
        case unknown
        case fileDoesntExist(hasPermission: Bool)
        case fileExistButNotExecutable
        case normal
    }

    init() {
        checkScriptingFileState()
    }

    func checkScriptingFileState() {
        let providerPath = ExternalTipper.Constants.providerPath
        let providerPathInString = ExternalTipper.Constants.providerPath.path
        if FileManager.default.fileExists(atPath: providerPathInString) {
            if FileManager.default.isExecutableFile(atPath: providerPathInString) {
                scriptingFileState = .normal
            } else {
                scriptingFileState = .fileExistButNotExecutable
            }
        } else {
            let hasPermission = providerPath.startAccessingSecurityScopedResource()
            scriptingFileState = .fileDoesntExist(hasPermission: hasPermission)
            providerPath.stopAccessingSecurityScopedResource()
        }
    }
}
