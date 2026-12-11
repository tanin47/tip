import Foundation

/// An AI chat tip: picking it opens a chat with Claude Code or Codex, starting with the configured prompt.
struct ChatTipConstructor: TipConstructable {

    let input: String
    let bundleID: String
    let configuration: Configuration

    func createTip() async -> [Tip] {
        let details = configuration.details
        let prompt = (details.command ?? "{input}").replacingOccurrences(of: "{input}", with: input)
        let label = configuration.name.replacingOccurrences(of: "{input}", with: input)
        return [
            Tip(
                type: .aiChat,
                label: label,
                value: prompt,
                agent: details.agent ?? ChatAgent.claude.rawValue,
                folder: details.folder,
                model: details.model,
                fast: details.fast,
                permissionMode: details.permissionMode
            )
        ]
    }
}
