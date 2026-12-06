import SwiftUI
import ServiceManagement

@MainActor
struct SettingsView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @ObservedObject var deviceStore: DeviceStore
    @ObservedObject var scheduler: MeasurementScheduler

    @AppStorage("loruv.climate.useFahrenheit")
    private var useFahrenheit = false
    @AppStorage("loruv.climate.menuBarDisplay")
    private var menuBarDisplay = "both"

    @State private var selectedTab = SettingsTab.general
    @State private var loginEnabled = false
    @State private var loginNeedsApproval = false
    @State private var showLoginError = false
    @State private var loginError = ""
    @Environment(\.scenePhase) private var scenePhase

    private enum SettingsTab: Hashable {
        case general, measurement, devices, details
    }

    private var reading: ClimateReading? {
        guard let id = deviceStore.selectedDeviceID else { return nil }
        return bluetooth.reading(for: id)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            generalSettings
                .tabItem { Label(L("General"), systemImage: "gearshape") }
                .tag(SettingsTab.general)
            measurementSettings
                .tabItem { Label(L("Measurement"), systemImage: "timer") }
                .tag(SettingsTab.measurement)
            DevicePickerView(
                bluetooth: bluetooth,
                deviceStore: deviceStore,
                scheduler: scheduler
            )
            .tabItem { Label(L("Devices"), systemImage: "sensor") }
            .tag(SettingsTab.devices)
            deviceDetails
                .tabItem { Label(L("Device Information"), systemImage: "info.circle") }
                .tag(SettingsTab.details)
        }
        .frame(minWidth: 820, idealWidth: 860, minHeight: 560, idealHeight: 620)
        .onAppear { updateLoginStatus() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { updateLoginStatus() }
        }
        .alert(L("Unable to change login settings"), isPresented: $showLoginError) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(verbatim: loginError)
        }
    }

    // MARK: - General
    private var generalSettings: some View {
        Form {
            Section(L("Preferences")) {
                Picker(L("Menu bar display"), selection: $menuBarDisplay) {
                    Text(L("Temperature only")).tag("temperature")
                    Text(L("Humidity only")).tag("humidity")
                    Text(L("Temperature and humidity")).tag("both")
                }
                .pickerStyle(.menu)

                Picker(L("Temperature unit"), selection: $useFahrenheit) {
                    Text(L("Celsius (°C)")).tag(false)
                    Text(L("Fahrenheit (°F)")).tag(true)
                }
                .pickerStyle(.segmented)

                LabeledContent(L("Language")) {
                    Text(L("System default")).foregroundStyle(.secondary)
                }
                LabeledContent(L("Appearance")) {
                    Text(L("System default")).foregroundStyle(.secondary)
                }
            }
            Section(L("Startup")) {
                Toggle(L("Launch at login"), isOn: Binding(
                    get: { loginEnabled },
                    set: { setLaunchAtLogin($0) }
                ))
                if loginNeedsApproval {
                    Label(L("Approval is required in System Settings."), systemImage: "exclamationmark.circle")
                        .foregroundStyle(.orange).font(.callout)
                    Button(L("Open Login Items Settings")) {
                        SMAppService.openSystemSettingsLoginItems()
                    }
                }
                Text(L("Start Loruv Climate automatically when you log in to your Mac."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(L("Privacy")) {
                Label(L("Your data stays on your Mac."), systemImage: "lock.shield")
                Label(L("No internet connection required"), systemImage: "network.slash")
            }
            Section(L("About")) {
                LabeledContent(L("Application")) { Text(verbatim: "Loruv Climate") }
                LabeledContent(L("Version")) { Text(verbatim: appVersion).monospacedDigit() }
                LabeledContent(L("Build")) { Text(verbatim: buildNumber).monospacedDigit() }
            }
        }
        .formStyle(.grouped)
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    // MARK: - Measurement
    private var measurementSettings: some View {
        Form {
            Section(L("Automatic measurement")) {
                Toggle(L("Enable automatic measurement"), isOn: Binding(
                    get: { scheduler.automaticEnabled },
                    set: { scheduler.setAutomaticEnabled($0) }
                ))
                Picker(L("Measurement interval"), selection: Binding(
                    get: { scheduler.intervalMinutes },
                    set: { scheduler.setIntervalMinutes($0) }
                )) {
                    ForEach(MeasurementScheduler.availableIntervals, id: \.self) { minutes in
                        Text(verbatim: intervalLabel(minutes)).tag(minutes)
                    }
                }
                .disabled(!scheduler.automaticEnabled)
                LabeledContent(L("Planned readings per day")) {
                    Text(verbatim: dailyReadings.formatted()).monospacedDigit()
                }
                if scheduler.automaticEnabled {
                    if scheduler.intervalMinutes < 15 {
                        Label(L("Frequent measurements may reduce battery life."), systemImage: "battery.25percent")
                            .foregroundStyle(.orange).font(.caption)
                    } else {
                        Label(L("Less frequent measurements help preserve battery life."), systemImage: "leaf")
                            .foregroundStyle(.secondary).font(.caption)
                    }
                } else {
                    Text(L("Measurements will only run when you refresh manually."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Section(L("Battery optimization")) {
                LabeledContent(L("Disconnect after each reading")) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green).accessibilityLabel(L("Enabled"))
                }
                LabeledContent(L("Background scanning")) {
                    Text(L("Disabled")).foregroundStyle(.secondary)
                }
                LabeledContent(L("Measurement timeout")) {
                    Text(verbatim: "15 " + L("seconds"))
                }
                LabeledContent(L("Device scan duration")) {
                    Text(verbatim: "10 " + L("seconds"))
                }
                Text(L("The sensor connection is closed after each measurement to help conserve battery power."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(L("Measurement status")) {
                LabeledContent(L("Current status")) {
                    Text(verbatim: bluetooth.status)
                        .foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                }
                LabeledContent(L("Next reading")) {
                    if let next = scheduler.nextReading, scheduler.automaticEnabled {
                        Text(next, format: .dateTime.day().month().hour().minute())
                    } else {
                        Text(L("Not scheduled")).foregroundStyle(.secondary)
                    }
                }
                Button { scheduler.refreshNow() } label: {
                    Label(L("Refresh now"), systemImage: "arrow.clockwise")
                }
                .disabled(bluetooth.isBusy || deviceStore.selectedDevice == nil)
            }
        }
        .formStyle(.grouped)
    }

    private var dailyReadings: Int {
        scheduler.automaticEnabled ? 1440 / scheduler.intervalMinutes : 0
    }

    // Separate branches avoid the previous Swift type-inference error.
    private func intervalLabel(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes) " + L(minutes == 1 ? "minute" : "minutes") }
        let hours = minutes / 60
        return "\(hours) " + L(hours == 1 ? "hour" : "hours")
    }

    // MARK: - Device Information
    private var deviceDetails: some View {
        Form {
            if let device = deviceStore.selectedDevice {
                Section(L("Device")) {
                    LabeledContent(L("Device name")) { Text(verbatim: device.name) }
                    LabeledContent(L("Model")) { Text(verbatim: device.model) }
                    LabeledContent(L("Connection type")) { Text(verbatim: "Bluetooth LE") }
                    LabeledContent(L("Device identifier")) {
                        Text(verbatim: device.id.uuidString)
                            .font(.caption.monospaced()).textSelection(.enabled)
                    }
                    LabeledContent(L("Firmware version")) {
                        Text(L("Not available")).foregroundStyle(.secondary)
                    }
                }
                Section(L("Battery information")) {
                    LabeledContent(L("Battery type")) { Text(verbatim: "CR2032") }
                    LabeledContent(L("Battery voltage")) {
                        if let reading {
                            Text(verbatim: reading.batteryVoltage.formatted(.number.precision(.fractionLength(3))) + " V")
                                .monospacedDigit()
                        } else { Text("—") }
                    }
                    LabeledContent(L("Estimated battery level")) {
                        if let reading {
                            Text((Double(reading.batteryPercentage) / 100).formatted(.percent))
                                .monospacedDigit()
                        } else { Text("—") }
                    }
                    if let reading {
                        ProgressView(value: Double(reading.batteryPercentage), total: 100)
                            .tint(reading.batteryPercentage <= 15 ? Color.red : reading.batteryPercentage <= 30 ? Color.orange : Color.green)
                    }
                    Text(L("Battery percentage is an estimate based on the measured voltage."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section(L("Bluetooth information")) {
                    LabeledContent(L("Connection status")) {
                        if bluetooth.isConnected {
                            Label(L("Connected"), systemImage: "checkmark.circle").foregroundStyle(.green)
                        } else { Text(L("Disconnected")).foregroundStyle(.secondary) }
                    }
                    LabeledContent(L("Last recorded signal strength")) {
                        if let signal = device.signalStrength {
                            Text(verbatim: "\(signal) dBm").monospacedDigit()
                        } else { Text("—") }
                    }
                    LabeledContent(L("Last recorded discovery")) {
                        Text(device.lastSeen, format: .dateTime.day().month().year().hour().minute())
                    }
                    LabeledContent(L("Last reading")) {
                        if let reading {
                            Text(reading.timestamp, format: .dateTime.day().month().year().hour().minute().second())
                        } else { Text(L("No measurement yet")).foregroundStyle(.secondary) }
                    }
                }
                Section {
                    Button { scheduler.refreshNow() } label: {
                        Label(L("Refresh device information"), systemImage: "arrow.clockwise")
                    }
                    .disabled(bluetooth.isBusy)
                }
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "thermometer.medium")
                        .font(.system(size: 38)).foregroundStyle(.secondary)
                    Text(L("No device selected")).font(.title2.bold())
                    Text(L("Add or select a sensor in the Devices tab."))
                        .foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button(L("Manage devices")) { selectedTab = .devices }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(32)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Launch at Login
    private func updateLoginStatus() {
        let status = SMAppService.mainApp.status
        loginEnabled = status == .enabled || status == .requiresApproval
        loginNeedsApproval = status == .requiresApproval
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = L("Unable to change login settings") + " (\((error as NSError).code))"
            showLoginError = true
        }
        updateLoginStatus()
    }
}
