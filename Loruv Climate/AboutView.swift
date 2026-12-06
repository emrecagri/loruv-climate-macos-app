import SwiftUI
import AppKit

@MainActor
struct AboutView: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    private var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 82, height: 82)
                .accessibilityHidden(true)

            VStack(spacing: 5) {
                Text(verbatim: "Loruv Climate")
                    .font(.largeTitle.bold())

                HStack(spacing: 4) {
                    Text(L("Version"))
                    Text(verbatim: version)
                    Text(verbatim: "(\(build))")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            Text(L("Temperature and humidity, right in your menu bar."))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            Text(L("Developed by Loruv."))
                .font(.headline)

            if let website = URL(string: "https://loruv.com") {
                Link(destination: website) {
                    Label("loruv.com", systemImage: "arrow.up.right.square")
                }
                .font(.callout)
                .help(L("Open Loruv website"))
            }

            Text(L("Designed for macOS."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
