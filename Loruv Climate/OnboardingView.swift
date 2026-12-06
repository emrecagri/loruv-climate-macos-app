import SwiftUI

@MainActor
struct OnboardingView: View {
    @ObservedObject var bluetooth: BluetoothManager
    @ObservedObject var deviceStore: DeviceStore
    @ObservedObject var scheduler: MeasurementScheduler
    var onFinish: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Image(systemName: "thermometer.medium")
                    .font(.system(size: 45, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 86, height: 86)
                    .background(LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24))
                    .accessibilityHidden(true)
                Text(L("Welcome to Loruv Climate")).font(.largeTitle.bold())
                Text(L("Monitor your environment directly from the menu bar."))
                    .foregroundStyle(.secondary).multilineTextAlignment(.center)
                HStack(spacing: 30) {
                    feature(L("Temperature"), symbol: "thermometer.medium", color: .orange)
                    feature(L("Humidity"), symbol: "drop.fill", color: .blue)
                    feature(L("Battery friendly"), symbol: "battery.100percent", color: .green)
                }
                Text(L("Select a sensor to get started.")).foregroundStyle(.secondary)
            }.padding(24).frame(maxWidth: .infinity)
            Divider()
            DevicePickerView(bluetooth: bluetooth, deviceStore: deviceStore, scheduler: scheduler, autoScan: true)
                .frame(maxHeight: .infinity)
            Divider()
            VStack(spacing: 12) {
                if let device = deviceStore.selectedDevice {
                    HStack { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green); Text(L("Selected device:")); Text(verbatim: device.name) }
                } else { Text(L("No device selected")).foregroundStyle(.secondary) }
                if #available(macOS 26.0, *) { finishButton.buttonStyle(.glassProminent) }
                else { finishButton.buttonStyle(.borderedProminent) }
                Label(L("Your data stays on your Mac."), systemImage: "lock.shield").font(.caption).foregroundStyle(.secondary)
            }.padding(20).frame(maxWidth: .infinity)
        }.frame(minWidth: 520, idealWidth: 600, minHeight: 580, idealHeight: 700)
    }
    private func feature(_ title: String, symbol: String, color: Color) -> some View {
        VStack(spacing: 8) { Image(systemName: symbol).font(.title2).foregroundStyle(color); Text(verbatim: title).font(.caption).foregroundStyle(.secondary) }.frame(minWidth: 80)
    }
    private var finishButton: some View {
        Button { bluetooth.stopDiscovery(); onFinish() } label: {
            Label(L("Get started"), systemImage: "arrow.right").frame(minWidth: 180).padding(.vertical, 4)
        }.controlSize(.large).keyboardShortcut(.defaultAction).disabled(deviceStore.selectedDevice == nil)
    }
}
