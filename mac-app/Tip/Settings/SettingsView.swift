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
        .frame(width: 800, height: 600)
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
