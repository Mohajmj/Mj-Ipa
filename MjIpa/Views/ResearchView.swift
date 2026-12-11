import SwiftUI

struct ResearchView: View {
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("research.intro").font(.subheadline).foregroundStyle(AppTheme.muted)
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("research.installedTitle", systemImage: "iphone.gen3.radiowaves.left.and.right").font(.headline).foregroundStyle(AppTheme.blue)
                            Text("research.installedBody").font(.subheadline).foregroundStyle(AppTheme.muted)
                            Text("research.installedStatus").font(.caption.weight(.semibold)).foregroundStyle(.orange)
                        }
                    }
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("research.sidTitle", systemImage: "signature").font(.headline).foregroundStyle(AppTheme.purple)
                            Text("research.sidBody").font(.subheadline).foregroundStyle(AppTheme.muted)
                            Text("research.sidStatus").font(.caption.weight(.semibold)).foregroundStyle(.orange)
                        }
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("tab.research")
    }
}
