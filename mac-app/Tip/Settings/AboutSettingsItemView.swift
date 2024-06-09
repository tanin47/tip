import SwiftUI

struct AboutSettingsItemView: View {

    var body: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .top) {
                Spacer()
                    .frame(width: 16)

                Image(systemName: "info.circle.fill")
                    .font(.system(size: 48))

                Spacer()
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tip")
                        .font(.largeTitle)
                        .bold()

                    if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                        let buildVersionNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
                    {
                        let fullVersion = "\(versionNumber) (\(buildVersionNumber))"
                        HStack {
                            Text(fullVersion)
                                .font(.caption)
                                .foregroundStyle(.gray)
                                .onTapGesture {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(fullVersion, forType: .string)
                                }

                            Button(action: {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(fullVersion, forType: .string)
                            }) {
                                Image(systemName: "doc.on.doc")
                                    .font(.caption2)
                            }
                        }
                    }

                    Button(R.string.localizable.settingsAboutTippro()) {
                        // Go to landing page and payment info
                        NSWorkspace.shared.open(URL(string: "")!)
                    }

                    Text("© Tanin Na Nakorn. All Rights Reserved.")
                        .font(.footnote)
                        .foregroundStyle(.gray)
                }
            }

            Divider()

            VStack(alignment: .leading) {
                Text(R.string.localizable.settingsAboutIssueFeedback())
                    .font(.headline)

                Text(R.string.localizable.settingsAboutIdeaForImprovement())
                    .font(.body)

                HStack {
                    Spacer()

                    Button(R.string.localizable.settingsAboutReport()) {
                        // Go to email?
                    }

                    Button(R.string.localizable.settingsAboutHelp()) {
                        // Go to help and documentation
                        NSWorkspace.shared.open(URL(string: "")!)
                    }
                }
            }
            .padding([.vertical], 8)
        }
        .padding([.horizontal], 32)
    }
}
