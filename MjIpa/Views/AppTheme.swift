import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.025, green: 0.045, blue: 0.105)
    static let surface = Color(red: 0.065, green: 0.09, blue: 0.17)
    static let blue = Color(red: 0.22, green: 0.48, blue: 1.0)
    static let purple = Color(red: 0.62, green: 0.34, blue: 0.98)
    static let muted = Color.white.opacity(0.62)
    static let gradient = LinearGradient(colors: [blue, purple], startPoint: .leading, endPoint: .trailing)
}

struct SurfaceCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.07), lineWidth: 1))
    }
}
