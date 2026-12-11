import SwiftUI

@main
struct MjIpaApp: App {
    @StateObject private var library = LibraryStore()
    @AppStorage("interfaceLanguage") private var language = "en"

    var body: some Scene {
        WindowGroup {
            MainTabView(library: library)
                .environment(\.locale, Locale(identifier: language))
                .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
                .preferredColorScheme(.dark)
        }
    }
}
