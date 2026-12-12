import SwiftUI
import MjIpaCore

struct DeviceSourceView: View {
    private let engine = ExtractionEngine()

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    sourceHeader(eyebrow: "device.eyebrow", title: "device.title", subtitle: "device.subtitle", symbol: "iphone.gen3")

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("source.status", systemImage: engine.isRegistered(.installedDeviceBundle) ? "checkmark.circle.fill" : "slash.circle.fill")
                                    .font(.headline)
                                    .foregroundStyle(engine.isRegistered(.installedDeviceBundle) ? .green : .orange)
                                Spacer()
                                Text(engine.isRegistered(.installedDeviceBundle) ? "source.available" : "source.unavailable")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(engine.isRegistered(.installedDeviceBundle) ? .green : .orange)
                            }
                            Text("device.unavailable.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("device.pipeline.title").font(.headline)
                        AccessStageRow(title: "device.stage.discovery", detail: "device.stage.discovery.detail", symbol: "square.grid.2x2", state: "source.notImplemented")
                        AccessStageRow(title: "device.stage.bundle", detail: "device.stage.bundle.detail", symbol: "app.dashed", state: "source.notTested")
                        AccessStageRow(title: "device.stage.read", detail: "device.stage.read.detail", symbol: "doc.text.magnifyingglass", state: "source.notTested")
                        AccessStageRow(title: "device.stage.copy", detail: "device.stage.copy.detail", symbol: "doc.on.doc", state: "source.notImplemented")
                        AccessStageRow(title: "device.stage.package", detail: "device.stage.package.detail", symbol: "archivebox", state: "source.notImplemented")
                    }

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("device.note.title", systemImage: "info.circle.fill")
                                .font(.headline)
                                .foregroundStyle(AppTheme.blue)
                            Text("device.note.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("tab.device")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(destination: SettingsView()) { Image(systemName: "gearshape") }
                    .accessibilityLabel("tab.settings")
            }
        }
    }
}

struct AppleAccountSourceView: View {
    private let engine = ExtractionEngine()

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    sourceHeader(eyebrow: "account.eyebrow", title: "account.title", subtitle: "account.subtitle", symbol: "person.crop.circle")

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("source.status", systemImage: engine.isRegistered(.appleAccountDownload) ? "checkmark.circle.fill" : "slash.circle.fill")
                                    .font(.headline)
                                    .foregroundStyle(engine.isRegistered(.appleAccountDownload) ? .green : .orange)
                                Spacer()
                                Text(engine.isRegistered(.appleAccountDownload) ? "source.available" : "source.unavailable")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(engine.isRegistered(.appleAccountDownload) ? .green : .orange)
                            }
                            Text("account.unavailable.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("account.recovery.title", systemImage: "arrow.clockwise.circle")
                                .font(.headline)
                                .foregroundStyle(AppTheme.purple)
                            Text("account.recovery.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("account.fairplay.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("account.privacy.title", systemImage: "lock.shield.fill")
                                .font(.headline)
                                .foregroundStyle(AppTheme.blue)
                            Text("account.privacy.body")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("tab.account")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(destination: SettingsView()) { Image(systemName: "gearshape") }
                    .accessibilityLabel("tab.settings")
            }
        }
    }
}

private func sourceHeader(eyebrow: LocalizedStringKey, title: LocalizedStringKey, subtitle: LocalizedStringKey, symbol: String) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        Text(eyebrow)
            .font(.caption.weight(.bold))
            .tracking(1.3)
            .foregroundStyle(AppTheme.blue)
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(.system(size: 31, weight: .bold, design: .rounded))
                Text(subtitle).font(.subheadline).foregroundStyle(AppTheme.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(AppTheme.gradient)
                .frame(width: 56, height: 56)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct AccessStageRow: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let symbol: String
    let state: LocalizedStringKey

    var body: some View {
        SurfaceCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(AppTheme.blue)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(title).font(.subheadline.weight(.semibold))
                        Spacer(minLength: 8)
                        Text(state).font(.caption.weight(.medium)).foregroundStyle(.orange)
                    }
                    Text(detail).font(.caption).foregroundStyle(AppTheme.muted).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
