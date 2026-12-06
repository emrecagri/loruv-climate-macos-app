import Foundation
import Combine
import CoreBluetooth

@MainActor
final class BluetoothManager: NSObject, ObservableObject,
    @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    @Published private(set) var discoveredDevices: [ClimateDevice] = []
    @Published private(set) var readings: [UUID: ClimateReading] = [:]
    @Published private(set) var status = L("Ready")
    @Published private(set) var isScanning = false
    @Published private(set) var isBusy = false
    @Published private(set) var isConnected = false
    private enum Operation: Equatable { case discovery, measurement(UUID) }
    private var operation: Operation?
    var isDiscovering: Bool { operation == .discovery && isBusy }
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var timeoutTask: Task<Void, Never>?
    private var disconnectTask: Task<Void, Never>?
    private var fallbackTask: Task<Void, Never>?
    private var pendingStatus: String?
    private var started = false
    private var usedCache = false
    private var triedNotifications = false
    private var retryScanAfterDisconnect = false
    private let serviceUUID = CBUUID(string: "EBE0CCB0-7A0A-4B0C-8A1A-6FF2997DA3A6")
    private let dataUUID = CBUUID(string: "EBE0CCC1-7A0A-4B0C-8A1A-6FF2997DA3A6")
    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }
    func startDiscovery() {
        guard !isBusy else { return }
        discoveredDevices.removeAll(); begin(.discovery, timeout: 10)
    }
    func stopDiscovery() { guard operation == .discovery else { return }; finish(L("Scan complete")) }
    func refresh(device: ClimateDevice) { guard !isBusy else { return }; begin(.measurement(device.id), timeout: 15) }
    func reading(for id: UUID) -> ClimateReading? { readings[id] }
    func cancel() { guard isBusy else { return }; finish(L("Operation cancelled")) }
    private func begin(_ op: Operation, timeout: Int) {
        operation = op; isBusy = true; started = false; usedCache = false; triedNotifications = false
        retryScanAfterDisconnect = false; pendingStatus = nil
        status = L("Preparing Bluetooth…")
        timeoutTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(timeout)) } catch { return }
            guard !Task.isCancelled, let self else { return }
            self.finish(self.operation == .discovery ? L("Scan complete") : L("Measurement timed out"))
        }
        checkBluetooth()
    }
    private func checkBluetooth() {
        guard let operation else { return }
        switch central.state {
        case .poweredOn:
            guard !started else { return }; started = true
            switch operation {
            case .discovery: startScan()
            case .measurement(let id):
                if let known = central.retrievePeripherals(withIdentifiers: [id]).first {
                    usedCache = true; connect(to: known)
                    fallbackTask = Task { @MainActor [weak self] in
                        do { try await Task.sleep(for: .seconds(5)) } catch { return }
                        guard !Task.isCancelled, let self, self.pendingStatus == nil,
                              let p = self.peripheral, p.state == .connecting else { return }
                        self.retryScanAfterDisconnect = true
                        self.status = L("Disconnecting…")
                        self.central.cancelPeripheralConnection(p)
                    }
                } else { startScan() }
            }
        case .poweredOff: complete(L("Bluetooth is off"))
        case .unauthorized: complete(L("Bluetooth permission denied"))
        case .unsupported: complete(L("Bluetooth is not supported"))
        case .resetting: complete(L("Bluetooth is resetting"))
        case .unknown: status = L("Preparing Bluetooth…")
        @unknown default: complete(L("Bluetooth unavailable"))
        }
    }
    private func startScan() {
        guard central.state == .poweredOn else { return }
        isScanning = true; status = L("Searching for devices…")
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }
    private func stopScan() {
        if central.state == .poweredOn, central.isScanning { central.stopScan() }
        isScanning = false
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) { checkBluetooth() }
    func centralManager(_ central: CBCentralManager, didDiscover device: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard isBusy, isScanning, pendingStatus == nil, let operation else { return }
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? device.name ?? ""
        switch operation {
        case .discovery:
            // Xiaomi's standard model name; do not connect during discovery.
            guard name.uppercased().contains("LYWSD03MMC") else { return }
            let item = ClimateDevice(id: device.identifier, name: name, model: "LYWSD03MMC",
                signalStrength: RSSI.intValue == 127 ? nil : RSSI.intValue, lastSeen: Date())
            if let i = discoveredDevices.firstIndex(where: { $0.id == item.id }) { discoveredDevices[i] = item }
            else { discoveredDevices.append(item) }
            discoveredDevices.sort { ($0.signalStrength ?? -127) > ($1.signalStrength ?? -127) }
        case .measurement(let id):
            guard device.identifier == id else { return }; connect(to: device)
        }
    }
    private func connect(to device: CBPeripheral) {
        stopScan(); peripheral = device; device.delegate = self
        status = L("Connecting…")
        if device.state == .connected { connected(device) }
        else { central.connect(device, options: nil) }
    }
    private func connected(_ device: CBPeripheral) {
        fallbackTask?.cancel(); fallbackTask = nil
        isConnected = true; status = L("Connected")
        device.discoverServices([serviceUUID])
    }
    func centralManager(_ central: CBCentralManager, didConnect device: CBPeripheral) {
        guard peripheral === device, isBusy, pendingStatus == nil, !retryScanAfterDisconnect else {
            central.cancelPeripheralConnection(device); return
        }
        connected(device)
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect device: CBPeripheral, error: Error?) {
        guard peripheral === device else { return }
        if let pendingStatus { complete(pendingStatus) }
        else if usedCache || retryScanAfterDisconnect { retryScan(device) }
        else { complete(L("Connection failed")) }
    }
    private func retryScan(_ device: CBPeripheral) {
        fallbackTask?.cancel(); fallbackTask = nil
        usedCache = false; retryScanAfterDisconnect = false; isConnected = false
        device.delegate = nil; peripheral = nil; startScan()
    }
    func peripheral(_ device: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral === device, pendingStatus == nil, !retryScanAfterDisconnect else { return }
        guard error == nil, let service = device.services?.first(where: { $0.uuid == serviceUUID }) else {
            finish(L("Sensor service not found")); return
        }
        device.discoverCharacteristics([dataUUID], for: service)
    }
    func peripheral(_ device: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral === device, pendingStatus == nil else { return }
        guard error == nil, let c = service.characteristics?.first(where: { $0.uuid == dataUUID }) else {
            finish(L("Sensor data not found")); return
        }
        status = L("Reading data…")
        if c.properties.contains(.read) { device.readValue(for: c) }
        else if c.properties.contains(.notify) { triedNotifications = true; device.setNotifyValue(true, for: c) }
        else { finish(L("Sensor cannot be read")) }
    }
    func peripheral(_ device: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === device, pendingStatus == nil, characteristic.uuid == dataUUID,
              case .measurement(let id)? = operation else { return }
        if error == nil, let data = characteristic.value, let reading = ClimateReading.decode(data) {
            readings[id] = reading; status = L("Data received")
            finish(L("Measurement complete · Disconnected"))
        } else if !triedNotifications, characteristic.properties.contains(.notify) {
            triedNotifications = true; device.setNotifyValue(true, for: characteristic)
        } else { finish(L("Invalid sensor data")) }
    }
    func peripheral(_ device: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        guard peripheral === device, pendingStatus == nil, characteristic.uuid == dataUUID else { return }
        if error != nil { finish(L("Sensor cannot be read")) }
    }
    private func finish(_ message: String) {
        guard isBusy, pendingStatus == nil else { return }
        timeoutTask?.cancel(); timeoutTask = nil; fallbackTask?.cancel(); fallbackTask = nil
        stopScan(); pendingStatus = message; retryScanAfterDisconnect = false
        if let peripheral, peripheral.state != .disconnected, central.state == .poweredOn {
            status = L("Disconnecting…"); central.cancelPeripheralConnection(peripheral)
            disconnectTask = Task { @MainActor [weak self] in
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                guard !Task.isCancelled, let self, self.pendingStatus != nil else { return }
                // Drop the old central manager if the OS never acknowledges cancellation.
                self.central.delegate = nil
                self.peripheral?.delegate = nil
                self.central = CBCentralManager(delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: false])
                self.complete(L("Disconnection not confirmed"))
            }
        } else { complete(message) }
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral device: CBPeripheral, error: Error?) {
        guard peripheral === device else { return }
        if let pendingStatus { complete(pendingStatus) }
        else if retryScanAfterDisconnect { retryScan(device) }
        else { complete(L("Connection lost")) }
    }
    private func complete(_ message: String) {
        timeoutTask?.cancel(); timeoutTask = nil; fallbackTask?.cancel(); fallbackTask = nil
        disconnectTask?.cancel(); disconnectTask = nil; stopScan()
        peripheral?.delegate = nil; peripheral = nil; operation = nil; pendingStatus = nil
        started = false; retryScanAfterDisconnect = false; isConnected = false; isBusy = false
        status = message
    }
}
