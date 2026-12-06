import Foundation
import Combine

@MainActor
final class MeasurementScheduler: ObservableObject {
    @Published private(set) var automaticEnabled: Bool
    @Published private(set) var intervalMinutes: Int
    @Published private(set) var nextReading: Date?
    static let availableIntervals = [1, 5, 10, 15, 30, 60, 120, 180, 360]
    private let bluetooth: BluetoothManager
    private let deviceStore: DeviceStore
    private let defaults = UserDefaults.standard
    private var task: Task<Void, Never>?
    private var running = false
    private let autoKey = "loruv.climate.automaticMeasurement"
    private let intervalKey = "loruv.climate.measurementInterval"
    init(bluetooth: BluetoothManager, deviceStore: DeviceStore) {
        self.bluetooth = bluetooth; self.deviceStore = deviceStore
        automaticEnabled = UserDefaults.standard.object(forKey: "loruv.climate.automaticMeasurement") as? Bool ?? true
        let saved = UserDefaults.standard.integer(forKey: "loruv.climate.measurementInterval")
        intervalMinutes = Self.availableIntervals.contains(saved) ? saved : 15
    }
    func start() { guard !running else { return }; running = true; tick() }
    func stop() { running = false; clear() }
    func refreshNow() {
        guard let device = deviceStore.selectedDevice, !bluetooth.isBusy else { return }
        bluetooth.refresh(device: device); scheduleNext()
    }
    func setAutomaticEnabled(_ enabled: Bool) {
        automaticEnabled = enabled; defaults.set(enabled, forKey: autoKey)
        scheduleNext()
    }
    func setIntervalMinutes(_ minutes: Int) {
        guard Self.availableIntervals.contains(minutes) else { return }
        intervalMinutes = minutes; defaults.set(minutes, forKey: intervalKey); scheduleNext()
    }
    func selectionDidChange() { clear(); tick() }
    private func clear() { task?.cancel(); task = nil; nextReading = nil }
    private func scheduleNext() {
        clear()
        guard running, automaticEnabled, deviceStore.selectedDevice != nil else { return }
        schedule(after: Double(intervalMinutes * 60))
    }
    private func schedule(after seconds: Double) {
        task?.cancel(); nextReading = Date().addingTimeInterval(seconds)
        task = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard !Task.isCancelled else { return }; self?.tick()
        }
    }
    private func tick() {
        guard running, automaticEnabled, let device = deviceStore.selectedDevice else { clear(); return }
        if bluetooth.isBusy { schedule(after: 5); return }
        bluetooth.refresh(device: device); scheduleNext()
    }
}
