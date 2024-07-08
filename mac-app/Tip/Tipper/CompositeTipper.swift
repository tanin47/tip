//
//  CompositeTipper.swift
//  Tip
//
//  Created by Tanin on 7/3/24.
//  Copyright © 2024 Tanin Na Nakorn. All rights reserved.
//

import Foundation

final class CompositeTipper: BaseTipper {
    private let builtInTipper = BuiltInTipper()
    private let externalTipper = ExternalTipper()

    override func makeTip(with args: [String]) -> [Tip] {
        var tips: [Tip] = []

        builtInTipper.continuous = continuous
        externalTipper.continuous = continuous
        tips.append(contentsOf: builtInTipper.makeTip(with: args))
        tips.append(contentsOf: externalTipper.makeTip(with: args))

        if tips.isEmpty {
            return [
                Tip(
                    type: .specialNotice,
                    label:
                        "No tips. You can customize your tips in Settings.",
                    specialNoticeCta: .openSettings
                )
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
