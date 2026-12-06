import Foundation
import Combine

@MainActor
final class DeviceStore: ObservableObject {
    private struct StoredState: Codable {
        var devices: [ClimateDevice] = []
        var selectedDeviceID: UUID?
    }
    @Published private var state = StoredState()
    private let defaults = UserDefaults.standard
    private let storageKey = "loruv.climate.devices.v1"
    var devices: [ClimateDevice] { state.devices }
    var selectedDeviceID: UUID? { state.selectedDeviceID }
    var selectedDevice: ClimateDevice? { devices.first { $0.id == selectedDeviceID } }
    var needsOnboarding: Bool { selectedDevice == nil }
    var hasDevices: Bool { !devices.isEmpty }
    init() {
        if let data = defaults.data(forKey: storageKey),
           let loaded = try? JSONDecoder().decode(StoredState.self, from: data) {
            state = loaded
            if selectedDevice == nil { state.selectedDeviceID = devices.first?.id }
        }
    }
    func addDevice(_ device: ClimateDevice, select: Bool = true) {
        if let i = devices.firstIndex(where: { $0.id == device.id }) {
            state.devices[i].lastSeen = device.lastSeen
            state.devices[i].signalStrength = device.signalStrength
        } else { state.devices.append(device) }
        if select || selectedDeviceID == nil { state.selectedDeviceID = device.id }
        save()
    }
    func selectDevice(_ id: UUID) {
        guard devices.contains(where: { $0.id == id }) else { return }
        state.selectedDeviceID = id; save()
    }
    func renameDevice(_ id: UUID, to newName: String) {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let i = devices.firstIndex(where: { $0.id == id }) else { return }
        state.devices[i].name = name; save()
    }
    func removeDevice(_ id: UUID) {
        state.devices.removeAll { $0.id == id }
        if selectedDeviceID == id { state.selectedDeviceID = devices.first?.id }
        save()
    }
    func updateDevice(_ id: UUID, signalStrength: Int?) {
        guard let i = devices.firstIndex(where: { $0.id == id }) else { return }
        state.devices[i].lastSeen = Date()
        if let signalStrength { state.devices[i].signalStrength = signalStrength }
        save()
    }
    private func save() {
        if let data = try? JSONEncoder().encode(state) { defaults.set(data, forKey: storageKey) }
    }
}
