import Foundation

struct EmptyTipConstrutor: TipConstructable {
    let input: String
    let bundleID: String
    let configuration: Configuration

    init(input: String = "", bundleID: String = "", configuration: Configuration = Configuration.empty) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func matches() -> Bool {
        return false
    }

    func createTip() async -> [Tip] {
        return []
    }
}
