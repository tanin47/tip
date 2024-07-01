//
//  Helpers.swift
//  Tip
//
//  Created by Tanin on 7/1/24.
//  Copyright © 2024 Tanin Na Nakorn. All rights reserved.
//

import Foundation

class Helpers {
    static func openTextEditor(_ path: URL) {
        Process.launchedProcess(
            launchPath: "/usr/bin/open",
            arguments: [
                "-a",
                "TextEdit",
                path.absoluteString,
            ]
        )
    }
}
