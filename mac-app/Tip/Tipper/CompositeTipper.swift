import Foundation

final class CompositeTipper: BaseTipper {
    private let builtInTipper = BuiltInTipper()
    private let externalTipper = ExternalTipper()

    override func makeTip(with args: [String]) async -> [Tip] {
        var tips: [Tip] = []

        builtInTipper.continuous = continuous
        externalTipper.continuous = continuous
        tips.append(contentsOf: await builtInTipper.makeTip(with: args))
        tips.append(contentsOf: await externalTipper.makeTip(with: args))

        if tips.isEmpty {
            return [
                Tip(type: .specialNotice, label: R.string.localizable.tipperNoTips(), specialNoticeCta: .openSettings)
            ]
        }

        for tip in tips {
            if tip.type == .specialNotice {
                return [tip]
            }
        }

        return tips
    }
}
