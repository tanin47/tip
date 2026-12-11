import Foundation

struct Tip: Codable, Hashable {
    enum ItemType: String, Codable {
        case specialNotice  // If this happens, then there will always be only one tip.
        case text
        case url
        case execute
        case aiChat = "ai_chat"
    }

    enum SpecialNoticeCta: String, Codable {
        case none
        case openSettings
        case openProgrammableTipsSettings
        case openLog
    }

    let type: ItemType
    private let _label: String?
    var label: String {
        if let _label {
            return _label
        } else {
            return value ?? ""
        }
    }
    let value: String?
    let args: [String]?
    let autoExecuteIfFirst: Bool?
    /// For an `ai_chat` item: `claude` or `codex` to chat with that agent through Tip's own chat script, with `value` as
    /// the first message. Without it, the provider script runs every turn of the chat with `args`.
    let agent: String?
    /// For an `ai_chat` item with an `agent`: the folder to run the agent in. Without it, the agent runs in Tip's own
    /// chat folder.
    let folder: String?
    /// For an `ai_chat` item with an `agent`: the model to use, e.g. `opus`. Without it, the agent's default.
    let model: String?
    /// For an `ai_chat` item with an `agent`: `true` to ask for the agent's fast mode.
    let fast: Bool?
    /// For an `ai_chat` item with the `claude` agent: the permission mode the chat starts in, e.g. `acceptEdits`.
    /// Without it, Claude Code asks before it does anything that needs your permission.
    let permissionMode: String?
    var specialNoticeCta: SpecialNoticeCta = .none

    private enum CodingKeys: String, CodingKey {
        case type
        case _label = "label"
        case value
        case args
        case autoExecuteIfFirst
        case agent
        case folder
        case model
        case fast
        case permissionMode
    }

    init(
        type: ItemType,
        label: String,
        value: String = "",
        args: [String]? = nil,
        autoExecuteIfFirst: Bool? = false,
        agent: String? = nil,
        folder: String? = nil,
        model: String? = nil,
        fast: Bool? = nil,
        permissionMode: String? = nil,
        specialNoticeCta: SpecialNoticeCta = .none
    ) {
        self.type = type
        self._label = label
        self.value = value
        self.args = args
        self.autoExecuteIfFirst = autoExecuteIfFirst
        self.agent = agent
        self.folder = folder
        self.model = model
        self.fast = fast
        self.permissionMode = permissionMode
        self.specialNoticeCta = specialNoticeCta
    }
}

func == (lhs: Tip, rhs: Tip) -> Bool {
    return lhs.type == rhs.type && lhs.label == rhs.label
}

extension Tip {
    static func noAction(
        label: String,
        value: String = "",
        args: [String]? = nil
    ) -> Tip {
        return Tip(type: .specialNotice, label: label, specialNoticeCta: .none)
    }

    static func openLog(
        label: String,
        value: String = "",
        args: [String]? = nil
    ) -> Tip {
        return Tip(type: .specialNotice, label: label, specialNoticeCta: .openLog)
    }

    static func openSettings(
        label: String,
        value: String = "",
        args: [String]? = nil
    ) -> Tip {
        return Tip(type: .specialNotice, label: label, specialNoticeCta: .openSettings)
    }

    static func openProgrammableTipsSettings(
        label: String,
        value: String = "",
        args: [String]? = nil
    ) -> Tip {
        return Tip(type: .specialNotice, label: label, specialNoticeCta: .openProgrammableTipsSettings)
    }
}
