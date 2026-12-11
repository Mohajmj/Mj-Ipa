import SwiftUI

struct SettingsView: View {
    @AppStorage("interfaceLanguage") private var language = "en"
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            Form {
                Section("settings.language") {
                    Picker("settings.language", selection: $language) {
                        Text("language.english").tag("en")
                        Text("language.arabic").tag("ar")
                    }.pickerStyle(.segmented)
                }
                Section("settings.about") {
                    LabeledContent("settings.version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                    Text("settings.localOnly").font(.footnote).foregroundStyle(AppTheme.muted)
                }
            }.scrollContentBackground(.hidden)
        }.navigationTitle("tab.settings")
    }
}
