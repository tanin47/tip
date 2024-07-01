import Foundation

struct EmptyTipConstrutor: TipConstructable {
    let input: String
    let bundleID: String
    let configuration: Configuration

    init(input: String = "", bundleID: String = "", configuration: Configuration = Configuration.Empty) {
        self.input = input
        self.bundleID = bundleID
        self.configuration = configuration
    }

    func matches() -> Bool {
        return false
    }

    func createTip() -> [Tip] {
        return []
    }
}
