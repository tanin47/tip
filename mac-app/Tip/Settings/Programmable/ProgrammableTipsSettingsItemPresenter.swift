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

    /// An instruction to paste into an AI agent so that it writes or changes the provider script.
    /// It's always in English, since it's addressed to the agent.
    /// The guide is linked at the git tag of this version (e.g. v5.0.0), so it describes what this app supports.
    static var aiInstruction: String {
        let ref =
            (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).map { "v\($0)" } ?? "main"
        return """
            Read https://github.com/tanin47/programmable-tooltip/blob/\(ref)/PROVIDER_SCRIPT.md and follow it to write a \
            provider script for Programmable Tooltip.

            [Insert what you want like]

            [For any selected text, offer "Translate to Japanese". When I pick it, translate the text with \
            https://api.mymemory.translated.net/get and show the Japanese translation in the tooltip.]
            """
    }

    init() {
        checkScriptingFileState()
    }

    func checkScriptingFileState() {
        let providerPathInString = ExternalTipper.Constants.providerPath.path
        if FileManager.default.fileExists(atPath: providerPathInString) {
            if FileManager.default.isExecutableFile(atPath: providerPathInString) {
                scriptingFileState = .normal
            } else {
                scriptingFileState = .fileExistButNotExecutable
            }
        } else {
            scriptingFileState = .fileDoesntExist(hasPermission: ScriptFolderAccess.hasAccess)
        }
    }
}
