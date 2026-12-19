import SwiftUI

@available(iOS 16, *)
struct ContentView: View {
    @StateObject var sharedVars = SharedVarsBetweenTabs()
    @ObservedObject private var notificationRouter = QuoteNotificationRouter.shared
    @Environment(\.scenePhase) private var scenePhase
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
        // Tapping a quote notification opens that quote's page
        .sheet(item: $notificationRouter.openQuote) { quote in
            NotificationQuoteView(quote: quote)
                .environmentObject(sharedVars)
        }
        // Tapping a "feedback resolved" notification opens Your feedback
        .sheet(isPresented: $notificationRouter.showFeedbackList) {
            NavigationStack {
                FeedbackHistoryView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { notificationRouter.showFeedbackList = false }
                        }
                    }
            }
            .environmentObject(sharedVars)
            .preferredColorScheme(palette.colorScheme)
        }
        // Check on launch and whenever the app comes back: a submission may have been resolved
        .task {
            FeedbackHistoryService.shared.refresh(notify: true)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                FeedbackHistoryService.shared.refresh(notify: true)
            }
        }
    }
}

/// Carries the quote from a tapped notification to the UI (a cold launch taps before ContentView exists,
/// so the quote waits here until the view shows it).
final class QuoteNotificationRouter: ObservableObject {
    static let shared = QuoteNotificationRouter()
    @Published var openQuote: Quote?
    /// Set when a "feedback resolved" notification is tapped
    @Published var showFeedbackList = false

    /// The quote a notification carries (nil for notifications without one, like the "no saved quotes" messages).
    static func quote(fromUserInfo info: [AnyHashable: Any]) -> Quote? {
        guard let id = info["quoteID"] as? Int, let text = info["quoteText"] as? String else { return nil }
        let author = info["quoteAuthor"] as? String
        return Quote(
            id: id,
            text: text,
            author: (author?.isEmpty ?? true) ? nil : author,
            classification: info["quoteClassification"] as? String,
            likes: nil
        )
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
