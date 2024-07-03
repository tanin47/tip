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

        tips.append(contentsOf: builtInTipper.makeTip(with: args))
        tips.append(contentsOf: externalTipper.makeTip(with: args))

        for tip in tips {
            if tip.type == .specialNotice {
                return [tip]
            }
        }

        return tips
    }
}
