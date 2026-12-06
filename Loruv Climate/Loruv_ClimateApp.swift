import SwiftUI
import AppKit

@main
@MainActor
struct Loruv_ClimateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self)
    private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                bluetooth: appDelegate.bluetooth,
                deviceStore: appDelegate.deviceStore,
                scheduler: appDelegate.scheduler,
                openSettings: { appDelegate.showSettings() },
                openAbout: { appDelegate.showAbout() }
            )
        } label: {
            MenuBarLabel(
                bluetooth: appDelegate.bluetooth,
                deviceStore: appDelegate.deviceStore
            )
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let bluetooth = BluetoothManager()
    let deviceStore = DeviceStore()
    lazy var scheduler = MeasurementScheduler(
        bluetooth: bluetooth,
        deviceStore: deviceStore
    )

    private var onboardingWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        if deviceStore.needsOnboarding {
            showOnboarding()
        } else {
            scheduler.start()
        }
    }

    // MARK: - Settings Window
    func showSettings() {
        if let window = settingsWindow {
            present(window)
            return
        }

        let settingsView = SettingsView(
            bluetooth: bluetooth,
            deviceStore: deviceStore,
            scheduler: scheduler
        )
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L("Settings")
        window.contentViewController = NSHostingController(rootView: settingsView)
        window.contentMinSize = NSSize(width: 820, height: 560)
        window.setContentSize(NSSize(width: 860, height: 620))
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.delegate = self
        window.center()
        settingsWindow = window
        present(window)
    }

    // MARK: - About Window
    func showAbout() {
        if let window = aboutWindow {
            present(window)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 360),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = L("About Loruv Climate")
        window.contentViewController = NSHostingController(rootView: AboutView())
        window.setContentSize(NSSize(width: 420, height: 360))
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.delegate = self
        window.center()
        aboutWindow = window
        present(window)
    }

    // MARK: - Onboarding Window
    private func showOnboarding() {
        if let window = onboardingWindow {
            present(window)
            return
        }
        let onboardingView = OnboardingView(
            bluetooth: bluetooth,
            deviceStore: deviceStore,
            scheduler: scheduler,
            onFinish: { [weak self] in self?.finishOnboarding() }
        )
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Loruv Climate"
        window.contentViewController = NSHostingController(rootView: onboardingView)
        window.contentMinSize = NSSize(width: 520, height: 580)
        window.setContentSize(NSSize(width: 600, height: 700))
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        onboardingWindow = window
        present(window)
    }

    private func present(_ window: NSWindow) {
        NSApplication.shared.activate()
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    private func finishOnboarding() {
        guard deviceStore.selectedDevice != nil else { return }
        bluetooth.stopDiscovery()
        onboardingWindow?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === onboardingWindow {
            bluetooth.stopDiscovery()
            onboardingWindow = nil
            scheduler.start()
        } else if window === settingsWindow {
            bluetooth.stopDiscovery()
            settingsWindow = nil
        } else if window === aboutWindow {
            aboutWindow = nil
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        scheduler.stop()
        bluetooth.cancel()
    }
}
