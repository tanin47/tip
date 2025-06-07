import Foundation

final class CompositeTipper: BaseTipper {
    private let builtInTipper = BuiltInTipper()
    private let externalTipper = ExternalTipper()

    override func makeTip(with args: [String]) async -> [Tip] {
        var tips: [Tip] = []

        builtInTipper.continuous = continuous
        externalTipper.continuous = continuous
        let builtinTipperResults = await builtInTipper.makeTip(with: args)
        let externalTipperResults = await externalTipper.makeTip(with: args)
        tips.append(contentsOf: builtinTipperResults)
        tips.append(contentsOf: externalTipperResults)

        if tips.isEmpty && !continuous {
            return [Tip.openSettings(label: R.string.localizable.tipperNoTips())]
        }

        for tip in tips {
            if tip.type == .specialNotice {
                return [tip]
            }
        }

        return tips
    }
}
