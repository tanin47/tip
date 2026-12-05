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
    static var aiInstruction: String {
        let path = ExternalTipper.Constants.providerPath.path
        return """
            Create or update my provider script for Programmable Tooltip (https://github.com/tanin47/tip), a macOS app \
            that shows a tooltip of actions for the text I select.

            The provider script:
            - It lives at: \(path)
            - If it already exists, read it first and add to it. Keep what's there unless I ask otherwise.
            - It must be executable (chmod 755). It can be written in any language.
            - Programmable Tooltip runs it as: provider.script <selected-text> --bundle-identifier <bundle-id>
            - It must print one JSON array of items on stdout and exit with status 0. Print [] when there is nothing \
            to offer.
            - It must finish within 15 seconds.

            The items:
            - {"type": "text", "label": "Shown label", "value": "Copied to the clipboard when picked"}
            - {"type": "url", "label": "Shown label", "value": "https://a-url-opened-when-picked"}
            - {"type": "execute", "label": "Shown label", "args": ["--some-flag", "some-value"]}
              When picked, the script is run again with only these args, and the items that run prints replace the \
            tooltip's content.

            Read the full guide before you write the script: \
            https://github.com/tanin47/tip/blob/main/PROVIDER_SCRIPT.md

            When you're done, run the script from a shell with the same arguments Programmable Tooltip uses, check \
            that it prints a valid JSON array, and tell me what you couldn't test.

            What I want:
            [Describe the tips you want here. For example: "When I select a ticket ID like ABC-123, offer to open it \
            in the browser."]
            """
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
