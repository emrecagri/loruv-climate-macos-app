import SwiftUI

@MainActor
struct DevicePickerView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @ObservedObject var deviceStore: DeviceStore
    @ObservedObject var scheduler: MeasurementScheduler
    var autoScan = false

    @State private var didAutoScan = false
    @State private var pendingDevice: ClimateDevice?
    @State private var deviceName = ""
    @State private var showNameAlert = false
    @State private var deviceToRemove: ClimateDevice?
    @State private var showRemoveAlert = false

    private var newDevices: [ClimateDevice] {
        bluetooth.discoveredDevices.filter { device in
            !deviceStore.devices.contains { $0.id == device.id }
        }
    }
    private var canChangeDevice: Bool { !bluetooth.isBusy || bluetooth.isDiscovering }

    var body: some View {
        Form {
            savedDevicesSection
            discoveredDevicesSection
            scanSection
        }
        .formStyle(.grouped)
        .onAppear {
            if autoScan && !didAutoScan {
                didAutoScan = true
                bluetooth.startDiscovery()
            }
        }
        .onDisappear { bluetooth.stopDiscovery() }
        .alert(L("Device name"), isPresented: $showNameAlert) {
            TextField(L("Enter device name"), text: $deviceName)
            Button(L("Cancel"), role: .cancel) { pendingDevice = nil }
            Button(L("Save")) { saveDevice() }
                .disabled(deviceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text(L("Choose a name to identify this sensor."))
        }
        .alert(L("Remove device?"), isPresented: $showRemoveAlert) {
            Button(L("Cancel"), role: .cancel) { deviceToRemove = nil }
            Button(L("Remove"), role: .destructive) { removeDevice() }
        } message: {
            Text(L("You can add this device again by scanning for nearby sensors."))
        }
    }

    private var savedDevicesSection: some View {
        Section(L("Saved devices")) {
            if deviceStore.devices.isEmpty {
                emptySavedDevicesView
            } else {
                ForEach(deviceStore.devices) { device in savedDeviceRow(device) }
            }
        }
    }

    // The Form supplies the native background; center the entire empty state.
    private var emptySavedDevicesView: some View {
        VStack(spacing: 12) {
            Image(systemName: "thermometer.medium")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(L("No saved devices"))
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(L("Scan for nearby sensors to get started."))
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 175, alignment: .center)
        .padding(.vertical, 12)
    }

    private func savedDeviceRow(_ device: ClimateDevice) -> some View {
        HStack(spacing: 12) {
            deviceIcon(device)
            deviceDetails(device)
            Spacer()
            if deviceStore.selectedDeviceID == device.id {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .help(L("Selected device"))
                    .accessibilityLabel(L("Selected device"))
            } else {
                Button(L("Select")) { selectDevice(device) }
                    .disabled(!canChangeDevice)
            }
            Button {
                pendingDevice = device
                deviceName = device.name
                showNameAlert = true
            } label: { Image(systemName: "pencil") }
            .buttonStyle(.borderless)
            .help(L("Rename device"))
            .accessibilityLabel(L("Rename device"))
            Button {
                deviceToRemove = device
                showRemoveAlert = true
            } label: { Image(systemName: "trash").foregroundStyle(.secondary) }
            .buttonStyle(.borderless)
            .disabled(!canChangeDevice)
            .help(L("Remove device"))
            .accessibilityLabel(L("Remove device"))
        }
        .padding(.vertical, 5)
    }

    private var discoveredDevicesSection: some View {
        Section(L("Nearby devices")) {
            if newDevices.isEmpty {
                if bluetooth.isDiscovering {
                    HStack(spacing: 12) {
                        ProgressView().controlSize(.small)
                        Text(L("Searching for devices…")).foregroundStyle(.secondary)
                    }
                } else {
                    Label(L("No new devices found"), systemImage: "antenna.radiowaves.left.and.right")
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(newDevices) { device in discoveredDeviceRow(device) }
            }
        }
    }

    private func discoveredDeviceRow(_ device: ClimateDevice) -> some View {
        HStack(spacing: 12) {
            deviceIcon(device)
            deviceDetails(device)
            Spacer()
            Button {
                bluetooth.stopDiscovery()
                pendingDevice = device
                deviceName = device.name
                showNameAlert = true
            } label: { Label(L("Add"), systemImage: "plus") }
            .disabled(!canChangeDevice)
        }
        .padding(.vertical, 5)
    }

    private func deviceIcon(_ device: ClimateDevice) -> some View {
        Image(systemName: "thermometer.medium")
            .font(.title2)
            .foregroundStyle(deviceStore.selectedDeviceID == device.id ? Color.accentColor : Color.secondary)
            .frame(width: 30)
    }

    private func deviceDetails(_ device: ClimateDevice) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: device.name).font(.body.weight(.medium))
            HStack(spacing: 6) {
                Text(verbatim: device.model)
                if let signal = device.signalStrength {
                    Image(systemName: signalIcon(signal))
                    Text(verbatim: "\(signal) dBm")
                }
            }
            .font(.caption).foregroundStyle(.secondary)
            Text(verbatim: "ID: \(device.id.uuidString.suffix(8))")
                .font(.caption2.monospaced()).foregroundStyle(.tertiary)
        }
    }

    private func signalIcon(_ signal: Int) -> String {
        signal >= -70 ? "wifi" : "wifi.exclamationmark"
    }

    private var scanSection: some View {
        Section {
            HStack {
                if bluetooth.isBusy { ProgressView().controlSize(.small) }
                Text(verbatim: bluetooth.status)
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                if bluetooth.isDiscovering {
                    Button { bluetooth.stopDiscovery() } label: {
                        Label(L("Stop scanning"), systemImage: "stop.circle")
                    }
                } else {
                    Button { bluetooth.startDiscovery() } label: {
                        Label(L("Scan for devices"), systemImage: "magnifyingglass")
                    }
                    .disabled(bluetooth.isBusy)
                }
            }
        } footer: {
            Text(L("Scanning does not establish a connection to your sensors."))
        }
    }

    private func saveDevice() {
        guard var device = pendingDevice else { return }
        let name = deviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        device.name = name
        if deviceStore.devices.contains(where: { $0.id == device.id }) {
            deviceStore.renameDevice(device.id, to: name)
        } else {
            deviceStore.addDevice(device, select: true)
            scheduler.selectionDidChange()
        }
        pendingDevice = nil
    }

    private func selectDevice(_ device: ClimateDevice) {
        guard canChangeDevice else { return }
        bluetooth.stopDiscovery()
        deviceStore.selectDevice(device.id)
        scheduler.selectionDidChange()
    }

    private func removeDevice() {
        guard let device = deviceToRemove, canChangeDevice else { return }
        bluetooth.stopDiscovery()
        let previousSelection = deviceStore.selectedDeviceID
        deviceStore.removeDevice(device.id)
        if previousSelection != deviceStore.selectedDeviceID {
            scheduler.selectionDidChange()
        }
        deviceToRemove = nil
    }
}
