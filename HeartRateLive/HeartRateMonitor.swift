import CoreBluetooth
import Foundation

/// Connects to any BLE heart rate strap (Polar H7, H9, H10, Wahoo, Garmin...)
/// using the standard Heart Rate Service (0x180D), and forwards each reading
/// to the Live Activity.
final class HeartRateMonitor: NSObject, ObservableObject {
    static let shared = HeartRateMonitor()

    static let heartRateService = CBUUID(string: "180D")
    static let heartRateMeasurement = CBUUID(string: "2A37")
    private static let restoreIdentifier = "HeartRateLive.central"

    enum Status: Equatable {
        case bluetoothOff, unauthorized, idle, scanning, connecting, connected
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var bpm: Int?
    @Published private(set) var hasSkinContact = true
    @Published private(set) var sensorName = "Polar H7"

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var wantsConnection = false

    var currentState: HeartRateAttributes.ContentState {
        HeartRateAttributes.ContentState(
            bpm: bpm ?? 0,
            isConnected: status == .connected && bpm != nil,
            hasSkinContact: hasSkinContact
        )
    }

    private override init() {
        super.init()
        // The restore identifier lets iOS relaunch the app in the background
        // when the strap sends data after the app was terminated by the system.
        central = CBCentralManager(
            delegate: self,
            queue: nil, // main queue
            options: [CBCentralManagerOptionRestoreIdentifierKey: Self.restoreIdentifier]
        )
    }

    // MARK: - Public

    func start() {
        wantsConnection = true
        guard central.state == .poweredOn else { return } // resumes in centralManagerDidUpdateState
        if status == .connected || status == .connecting { return }
        findStrap()
    }

    func stop() {
        wantsConnection = false
        central.stopScan()
        if let peripheral { central.cancelPeripheralConnection(peripheral) }
        status = .idle
        bpm = nil
        notify()
    }

    // MARK: - Private

    private func findStrap() {
        // A strap already connected to the phone (e.g. by another app) won't advertise.
        if let connected = central
            .retrieveConnectedPeripherals(withServices: [Self.heartRateService]).first {
            connect(connected)
            return
        }
        status = .scanning
        // Scanning with an explicit service UUID also works in the background.
        central.scanForPeripherals(withServices: [Self.heartRateService])
    }

    private func connect(_ p: CBPeripheral) {
        central.stopScan()
        peripheral = p
        p.delegate = self
        sensorName = p.name ?? "Heart rate sensor"
        status = .connecting
        central.connect(p)
    }

    /// Pushes the latest state to the Live Activity (throttled there).
    private func notify() {
        let state = currentState
        Task { @MainActor in
            LiveActivityManager.shared.update(state)
        }
    }
}

// MARK: - CBCentralManagerDelegate

extension HeartRateMonitor: CBCentralManagerDelegate {
    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        // Called before centralManagerDidUpdateState after a background relaunch.
        if let restored = (dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral])?.first {
            peripheral = restored
            restored.delegate = self
            sensorName = restored.name ?? sensorName
            wantsConnection = true
        }
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            guard wantsConnection else { return }
            if let peripheral {
                if peripheral.state == .connected {
                    status = .connected
                    peripheral.discoverServices([Self.heartRateService])
                } else {
                    connect(peripheral)
                }
            } else {
                findStrap()
            }
        case .unauthorized:
            status = .unauthorized
        default:
            status = .bluetoothOff
            bpm = nil
            notify()
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        guard status == .scanning else { return }
        connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        status = .connected
        peripheral.discoverServices([Self.heartRateService])
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        guard wantsConnection else { status = .idle; return }
        status = .connecting
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        bpm = nil
        guard wantsConnection else {
            status = .idle
            notify()
            return
        }
        // A pending connect never times out: iOS reconnects automatically
        // (even in the background) as soon as the strap is back in range.
        status = .connecting
        notify()
        central.connect(peripheral)
    }
}

// MARK: - CBPeripheralDelegate

extension HeartRateMonitor: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?
            .first(where: { $0.uuid == Self.heartRateService }) else { return }
        peripheral.discoverCharacteristics([Self.heartRateMeasurement], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        guard let characteristic = service.characteristics?
            .first(where: { $0.uuid == Self.heartRateMeasurement }) else { return }
        peripheral.setNotifyValue(true, for: characteristic)
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard characteristic.uuid == Self.heartRateMeasurement,
              let data = characteristic.value,
              let measurement = HeartRateMeasurement(data) else { return }
        bpm = measurement.bpm
        hasSkinContact = measurement.skinContact ?? true
        notify()
    }
}

// MARK: - Parsing

/// Parses the standard Heart Rate Measurement characteristic (0x2A37).
struct HeartRateMeasurement {
    let bpm: Int
    /// nil when the sensor doesn't support contact detection.
    let skinContact: Bool?

    init?(_ data: Data) {
        let bytes = [UInt8](data)
        guard bytes.count >= 2 else { return nil }
        let flags = bytes[0]

        if flags & 0x01 == 0 {
            bpm = Int(bytes[1])                              // UInt8 format
        } else {
            guard bytes.count >= 3 else { return nil }
            bpm = Int(bytes[1]) | (Int(bytes[2]) << 8)       // UInt16 format
        }

        let contactSupported = flags & 0x04 != 0
        skinContact = contactSupported ? (flags & 0x02 != 0) : nil
    }
}
