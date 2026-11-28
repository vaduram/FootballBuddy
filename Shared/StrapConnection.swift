import AppCore
import CoreBluetooth
import Foundation

/// A Bluetooth heart rate strap or armband (standard Heart Rate Service) connected straight to
/// the watch app: heart rate every second instead of about every 5 s from the watch sensor.
final class StrapConnection: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    enum Status: Equatable {
        case off
        case bluetoothUnavailable
        case searching
        case connecting(String)
        case connected(String)
    }

    struct Candidate: Identifiable, Equatable {
        let id: UUID
        let name: String
    }

    var onStatus: ((Status) -> Void)?
    var onCandidates: (([Candidate]) -> Void)?
    var onMeasurement: ((HeartRateMeasurement, Date) -> Void)?

    private static let savedKey = "strapIdentifier"
    private static let service = CBUUID(string: HeartRateMeasurement.serviceUUID)
    private static let characteristic = CBUUID(string: HeartRateMeasurement.characteristicUUID)

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var found: [UUID: CBPeripheral] = [:]
    private var wantsScan = false
    /// Set by `stop()`, so the drop-out reconnect below leaves the strap alone.
    private var stopped = false

    var savedIdentifier: UUID? {
        UserDefaults.standard.string(forKey: Self.savedKey).flatMap(UUID.init(uuidString:))
    }

    /// Reconnects to the remembered strap, if any. The central is created lazily, so the
    /// Bluetooth permission prompt appears only for players who use a strap.
    func start() {
        guard savedIdentifier != nil else { return }
        stopped = false
        makeCentral()
    }

    func search() {
        stopped = false
        wantsScan = true
        found.removeAll()
        if let central, central.state == .poweredOn {
            central.scanForPeripherals(withServices: [Self.service])
            onStatus?(.searching)
        } else {
            makeCentral()
        }
    }

    func connect(_ id: UUID) {
        guard let central, let target = found[id] ?? central.retrievePeripherals(withIdentifiers: [id]).first else { return }
        UserDefaults.standard.set(id.uuidString, forKey: Self.savedKey)
        stopped = false
        central.stopScan()
        wantsScan = false
        peripheral = target
        target.delegate = self
        onStatus?(.connecting(target.name ?? String(localized: "Strap")))
        central.connect(target)
    }

    func forget() {
        UserDefaults.standard.removeObject(forKey: Self.savedKey)
        stop()
    }

    /// Disconnects and stops scanning but keeps the remembered strap for next time.
    func stop() {
        stopped = true
        wantsScan = false
        central?.stopScan()
        if let peripheral { central?.cancelPeripheralConnection(peripheral) }
        peripheral = nil
        onStatus?(.off)
    }

    private func makeCentral() {
        if central == nil {
            central = CBCentralManager(delegate: self, queue: nil)
        }
    }

    // MARK: CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else {
            onStatus?(central.state == .poweredOff || central.state == .unauthorized ? .bluetoothUnavailable : .off)
            return
        }
        if wantsScan {
            central.scanForPeripherals(withServices: [Self.service])
            onStatus?(.searching)
        } else if !stopped, let id = savedIdentifier {
            connect(id)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        found[peripheral.identifier] = peripheral
        onCandidates?(found.values.map { Candidate(id: $0.identifier, name: $0.name ?? String(localized: "Heart rate sensor")) }
            .sorted { $0.name < $1.name })
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        onStatus?(.connected(peripheral.name ?? String(localized: "Strap")))
        peripheral.discoverServices([Self.service])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        onStatus?(.off)
    }

    /// Straps drop out (out of range, loose contact): reconnect to the remembered one.
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard !stopped, savedIdentifier == peripheral.identifier else { return }
        onStatus?(.connecting(peripheral.name ?? String(localized: "Strap")))
        central.connect(peripheral)
    }

    // MARK: CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] where service.uuid == Self.service {
            peripheral.discoverCharacteristics([Self.characteristic], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for characteristic in service.characteristics ?? [] where characteristic.uuid == Self.characteristic {
            peripheral.setNotifyValue(true, for: characteristic)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let data = characteristic.value, let measurement = HeartRateMeasurement(data) else { return }
        onMeasurement?(measurement, Date())
    }
}
