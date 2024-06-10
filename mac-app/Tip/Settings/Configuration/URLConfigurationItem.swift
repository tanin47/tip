import Foundation

struct URLTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .url
    let name: String
    let description: String
    let configValue: [ConfigurationItemValue]
}
