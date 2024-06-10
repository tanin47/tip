import Foundation

struct ExecuteTipConfigurationItem: ConfigurationItem {
    let type: Tip.ItemType = .execute
    let name: String
    let description: String
    let configValue: ConfigurationItemValue
}
