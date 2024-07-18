//
//  RestoreButton.swift
//  Tip
//
//  Created by Tanin on 7/18/24.
//  Copyright © 2024 Tanin Na Nakorn. All rights reserved.
//

import Foundation
import StoreHelper
import StoreKit
import SwiftUI

struct RestoreButton: View {

    @State
    var loading: Bool = false

    @State
    var done: Bool = false

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            if done {
                Image(systemName: "checkmark.circle")
                    .foregroundColor(.green)
                Text(R.string.localizable.settingsPurchaseProRestoreDone())
                    .foregroundStyle(.green)
            } else {
                if loading {
                    ProgressView()
                        .controlSize(.small)
                }

                Button(R.string.localizable.settingsPurchaseProRestoreTitle()) {
                    done = false
                    loading = true
                    Task {
                        do {
                            try await AppStore.sync()
                            done = true
                        } catch let error {
                            // Do nothing. Too lazy.
                        }
                        loading = false
                    }
                }
                .controlSize(.large)
                .disabled(loading)
            }
        }
    }
}
