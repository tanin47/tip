import SwiftUI

struct SettingsView: View {
    @State private var selectedTab: Int = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsItemView()
                .tabItem {
                    self.tabbarItem(text: "General", image: "gearshape")
                }
            
            AboutSettingsItemView()
                .tabItem {
                    self.tabbarItem(text: "About", image: "info.circle.fill")
                }
        }
        .frame(width: 450, height: 300)
    }
    
    func tabbarItem(text: String, image: String) -> some View {
        VStack {
            Image(systemName: image)
                .imageScale(.large)
                .frame(width: 24, height: 24)
            Text(text)
        }
    }
}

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
                    
                    if let versionNumber = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String, let buildVersionNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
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
                    
                    Button("Become Tip Pro") {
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
                Text("Feedback & Issues")
                    .font(.headline)
                
                Text("Got an idea to improve? Or something doesn't work as expected? Please let us know")
                    .font(.body)
                
                HStack {
                    Spacer()
                    
                    Button("Report a bug") {
                        // Go to email?
                    }
                    
                    Button("Help & Documentation") {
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

struct GeneralSettingsItemView: View {
    
    var body: some View {
        Text("About Setting")
            .font(.title)
    }
}
