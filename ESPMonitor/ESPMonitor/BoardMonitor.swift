import Foundation
import CoreBluetooth
import Combine

/// ESP32 Agent ボードの status（特性 ...0003）のJSON。
/// MTUが小さい時は {"up","rst","usb","net","ap","ble":{"mtu"}} の縮小形が来るので、
/// キーは全て Optional で受ける。
struct BoardStatus: Decodable {
    struct BleInfo: Decodable {
        var mtu: Int?
        var phy: Int?
        var kbps: Int?
        var drop: Int?
        var rdrop: Int?
        var n: Int?
    }
    struct UdpInfo: Decodable {
        var n: Int?
        var kbps: Int?
        var nack: Int?
        var drop: Int?
    }
    var up: Int64?
    var rst: String?
    var heap: Int?
    var psram: Int?
    var usb: String?
    var net: String?
    var ip: String?
    var sta: Int?
    var ap: String?
    var w: Int?
    var h: Int?
    var kbps: Int?
    var fps: Double?
    var idr: Int?
    var gop: Int?
    var ble: BleInfo?
    var udp: UdpInfo?
}

/// net（特性 ...0005）のJSON。
/// vtok は秘密トークンなので、デコード自体せず画面にも出さない。
struct NetConfig: Decodable {
    var mode: String?
    var ssid: String?
    var pass: String?
    var ip: String?
}

struct DiscoveredDevice: Identifiable {
    let id: UUID
    let peripheral: CBPeripheral
    var name: String
    var rssi: Int
}

/// ESP32 Agent ボードへの BLE 接続と status / net 特性だけを扱う監視クラス。
/// cmd（...0001）と video（...0004）には触らない（監視専用）。
final class BoardMonitor: NSObject, ObservableObject {
    static let serviceUUID = CBUUID(string: "6e400001-a9e8-4b1b-9c39-6d6f8a3c0000")
    static let statusUUID = CBUUID(string: "6e400001-a9e8-4b1b-9c39-6d6f8a3c0003")
    static let netUUID = CBUUID(string: "6e400001-a9e8-4b1b-9c39-6d6f8a3c0005")

    @Published var bluetoothReady = false
    @Published var isScanning = false
    @Published var devices: [DiscoveredDevice] = []
    @Published var connectionText = "未接続"
    @Published var isConnected = false
    @Published var connectedName: String?
    @Published var status: BoardStatus?
    @Published var netConfig: NetConfig?
    @Published var lastMessage: String?

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var statusChar: CBCharacteristic?
    private var netChar: CBCharacteristic?
    private let decoder = JSONDecoder()

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    // MARK: - スキャン / 接続

    func toggleScan() {
        if isScanning {
            stopScan()
        } else {
            startScan()
        }
    }

    func startScan() {
        guard central.state == .poweredOn else {
            lastMessage = "Bluetoothが使えません（設定でBluetoothとこのアプリへの許可を確認してください）"
            return
        }
        devices.removeAll()
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        isScanning = true
    }

    func stopScan() {
        central.stopScan()
        isScanning = false
    }

    func connect(_ device: DiscoveredDevice) {
        stopScan()
        peripheral = device.peripheral
        connectedName = device.name
        connectionText = "接続中…"
        central.connect(device.peripheral, options: nil)
    }

    func disconnect() {
        if let p = peripheral {
            central.cancelPeripheralConnection(p)
        }
    }

    // MARK: - net 特性

    /// net を読む。暗号化必須の特性なので、初回は iOS のペアリングダイアログが出る。
    func readNet() {
        guard let p = peripheral, let ch = netChar else {
            lastMessage = "net特性がまだ見つかっていません"
            return
        }
        p.readValue(for: ch)
    }

    func writeAPMode() {
        writeNetJSON(["mode": "ap"])
    }

    func writeSTAMode(ssid: String, pass: String) {
        writeNetJSON(["mode": "sta", "ssid": ssid, "pass": pass])
    }

    private func writeNetJSON(_ dict: [String: String]) {
        guard let p = peripheral, let ch = netChar else {
            lastMessage = "net特性がまだ見つかっていません"
            return
        }
        guard let data = try? JSONSerialization.data(withJSONObject: dict, options: [.sortedKeys]) else {
            lastMessage = "JSONの生成に失敗しました"
            return
        }
        p.writeValue(data, for: ch, type: .withResponse)
        lastMessage = "ネットワーク設定を書き込みました: " + (String(data: data, encoding: .utf8) ?? "")
    }
}

// MARK: - CBCentralManagerDelegate

extension BoardMonitor: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothReady = (central.state == .poweredOn)
        switch central.state {
        case .poweredOn:
            break
        case .unauthorized:
            lastMessage = "Bluetoothの使用が許可されていません（設定 > ESPMonitor > Bluetooth）"
        case .poweredOff:
            lastMessage = "Bluetoothがオフになっています"
        default:
            break
        }
        if central.state != .poweredOn {
            isScanning = false
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        let advName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = peripheral.name ?? advName ?? ""
        guard name.hasPrefix("ESP32 Agent") else { return }
        if let idx = devices.firstIndex(where: { $0.id == peripheral.identifier }) {
            devices[idx].rssi = RSSI.intValue
            devices[idx].name = name
        } else {
            devices.append(DiscoveredDevice(id: peripheral.identifier,
                                             peripheral: peripheral,
                                             name: name,
                                             rssi: RSSI.intValue))
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connectionText = "接続中（サービス検索中）…"
        peripheral.delegate = self
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        connectionText = "未接続"
        lastMessage = "接続に失敗しました: " + (error?.localizedDescription ?? "不明なエラー")
        self.peripheral = nil
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        isConnected = false
        connectionText = "未接続"
        statusChar = nil
        netChar = nil
        self.peripheral = nil
        if let error = error {
            lastMessage = "切断されました: " + error.localizedDescription
        }
    }
}

// MARK: - CBPeripheralDelegate

extension BoardMonitor: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error = error {
            lastMessage = "サービス検索に失敗しました: " + error.localizedDescription
            return
        }
        for service in peripheral.services ?? [] where service.uuid == Self.serviceUUID {
            // 監視に必要な status と net だけを探す（cmd / video には触らない）
            peripheral.discoverCharacteristics([Self.statusUUID, Self.netUUID], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        if let error = error {
            lastMessage = "特性の検索に失敗しました: " + error.localizedDescription
            return
        }
        for ch in service.characteristics ?? [] {
            if ch.uuid == Self.statusUUID {
                statusChar = ch
                peripheral.setNotifyValue(true, for: ch) // 約1秒ごとのJSON通知を購読
                peripheral.readValue(for: ch)            // 初回Read
            } else if ch.uuid == Self.netUUID {
                netChar = ch
            }
        }
        if netChar != nil {
            isConnected = true
            connectionText = "接続済み: " + (connectedName ?? peripheral.name ?? "ESP32 Agent")
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error = error {
            lastMessage = "読み取りエラー: " + error.localizedDescription
            return
        }
        guard let data = characteristic.value else { return }
        if characteristic.uuid == Self.statusUUID {
            if let s = try? decoder.decode(BoardStatus.self, from: data) {
                status = s
            } else {
                lastMessage = "status JSONの解析に失敗しました"
            }
        } else if characteristic.uuid == Self.netUUID {
            if let n = try? decoder.decode(NetConfig.self, from: data) {
                netConfig = n
            } else {
                lastMessage = "net JSONの解析に失敗しました"
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didWriteValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error = error {
            lastMessage = "書き込みエラー: " + error.localizedDescription
        }
    }
}
