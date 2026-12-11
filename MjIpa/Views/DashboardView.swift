import SwiftUI

struct DashboardView: View {
    @ObservedObject var library: LibraryStore
    @Binding var showImporter: Bool

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("dashboard.eyebrow").font(.caption.weight(.bold)).tracking(1.4).foregroundStyle(AppTheme.blue)
                        Text("dashboard.title").font(.system(size: 34, weight: .bold, design: .rounded))
                        Text("dashboard.subtitle").font(.subheadline).foregroundStyle(AppTheme.muted)
                    }
                    SurfaceCard {
                        HStack(spacing: 16) {
                            Image(systemName: "shippingbox.fill").font(.title2).foregroundStyle(.white).frame(width: 54, height: 54).background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 17))
                            VStack(alignment: .leading, spacing: 5) {
                                Text("dashboard.libraryCount").font(.headline)
                                Text("\(library.records.count)").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(AppTheme.blue)
                            }
                            Spacer()
                        }
                    }
                    Button { showImporter = true } label: {
                        Label("action.import", systemImage: "plus")
                            .font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 18))
                    }
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("dashboard.privacyTitle", systemImage: "lock.shield.fill").font(.headline).foregroundStyle(AppTheme.blue)
                            Text("dashboard.privacyBody").font(.subheadline).foregroundStyle(AppTheme.muted)
                        }
                    }
                    if let recent = library.records.first {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("dashboard.recent").font(.headline)
                            NavigationLink(value: recent) {
                                SurfaceCard {
                                    HStack {
                                        Image(systemName: "doc.zipper").foregroundStyle(AppTheme.purple)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(recent.metadata?.appName ?? recent.originalFilename).font(.headline).lineLimit(1)
                                            Text(recent.formattedSize).font(.caption).foregroundStyle(AppTheme.muted)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.forward").font(.caption).foregroundStyle(AppTheme.muted)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        .navigationDestination(for: IPARecord.self) { record in IPAInspectorView(record: record, library: library) }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("tab.dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }
}
