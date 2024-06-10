import Foundation

struct TextTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .text
    let name: String
    let description: String
    let configValue: ConfigurationItemValue
}
