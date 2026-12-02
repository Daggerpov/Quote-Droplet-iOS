import SwiftUI

@available(iOS 16, *)
struct ContentView: View {
    @StateObject var sharedVars = SharedVarsBetweenTabs()
    @State private var selectedTab: AppTab = .droplets
    /// +1 when the last switch went to a tab further right, -1 when it went left
    @State private var tabDirection: CGFloat = 1

    private var tabSelection: Binding<AppTab> {
        Binding(
            get: { selectedTab },
            set: { newTab in
                if newTab != selectedTab {
                    tabDirection = newTab.rawValue > selectedTab.rawValue ? 1 : -1
                }
                selectedTab = newTab
            }
        )
    }

    var body: some View {
        let palette = sharedVars.palette
        TabView(selection: tabSelection) {
            DropletsView()
                .modifier(TabEntrance(isActive: selectedTab == .droplets))
                .modifier(TabBarStyling())
                .tabItem {
                    Label("Droplets", systemImage: "drop.fill")
                }
                .tag(AppTab.droplets)
            SearchView()
                .modifier(TabEntrance(isActive: selectedTab == .search))
                .modifier(TabBarStyling())
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .tag(AppTab.search)
            TopView()
                .modifier(TabEntrance(isActive: selectedTab == .top))
                .modifier(TabBarStyling())
                .tabItem {
                    Label("Top", systemImage: "trophy.fill")
                }
                .tag(AppTab.top)
            CommunityView()
                .modifier(TabEntrance(isActive: selectedTab == .community))
                .modifier(TabBarStyling())
                .tabItem {
                    Label("Community", systemImage: "person.2.fill")
                }
                .tag(AppTab.community)
            SettingsView()
                .modifier(TabEntrance(isActive: selectedTab == .settings))
                .modifier(TabBarStyling())
                .tabItem {
                    Label("Settings", systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.settings)
        }
        .environment(\.tabEntranceDirection, tabDirection)
        .tint(palette.accent)
        // Light palettes get the light system chrome (status bar, sheets, pickers), dark ones dark
        .preferredColorScheme(palette.colorScheme)
        .environmentObject(sharedVars)
    }
}

/// The bottom tabs, in display order
enum AppTab: Int {
    case droplets, search, top, community, settings
}

class SharedVarsBetweenTabs: ObservableObject {
    @Published var colorPaletteIndex: Int

    static let customColorKeys = [
        "widgetCustomColorPaletteFirstIndex",
        "widgetCustomColorPaletteSecondIndex",
        "widgetCustomColorPaletteThirdIndex",
    ]

    private static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: "group.selectedSettings")
    }

    init() {
        Self.loadCustomPalette()
        colorPaletteIndex = Self.sharedDefaults?.integer(forKey: "widgetColorPaletteIndex") ?? 0
    }

    var palette: AppPalette { appPalette(colorPaletteIndex) }

    /// Re-reads the selected palette and custom colors (also written by the widget's settings).
    func reloadFromDefaults() {
        Self.loadCustomPalette()
        let index = Self.sharedDefaults?.integer(forKey: "widgetColorPaletteIndex") ?? 0
        if index != colorPaletteIndex {
            colorPaletteIndex = index
        }
    }

    static func loadCustomPalette() {
        for (i, key) in customColorKeys.enumerated() {
            let hex = sharedDefaults?.string(forKey: key) ?? defaultCustomPaletteHex[i]
            colorPalettes[customPaletteIndex][i] = Color(hex: hex)
        }
    }
}

@available(iOS 16, *)
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
