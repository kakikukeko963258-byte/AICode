import SwiftUI
import CoreBluetooth
import GameController

/// タイムスタンプ付きイベントログ（実験画面と中継エンジンで共有）。
/// 「何が・いつ起きたか」を実機で目視確認するためのもの。
final class EventLog: ObservableObject {
    struct Entry: Identifiable {
        let id = UUID()
        let text: String
    }

    @Published private(set) var entries: [Entry] = []

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    func add(_ message: String) {
        let entry = Entry(text: "[\(Self.formatter.string(from: Date()))] \(message)")
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.entries.append(entry)
            if self.entries.count > 300 {
                self.entries.removeFirst(self.entries.count - 300)
            }
        }
    }
}

struct BLEPeripheralInfo: Identifiable {
    let id: UUID
    var name: String
    var rssi: Int
}

/// CoreBluetooth の全サービス対象スキャン。
/// Wiiリモコンは Bluetooth Classic 専用で BLE アドバタイズを出さないため、
/// ここには原理的に現れない。逆に、周囲のBLE機器が一覧に出れば
/// 「スキャン自体は本当に動いている」ことの証明になる。
final class BLEScanner: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published private(set) var peripherals: [BLEPeripheralInfo] = []
    @Published private(set) var isScanning = false
    @Published private(set) var bluetoothState = "不明"

    private var central: CBCentralManager?
    private var seen: [UUID: BLEPeripheralInfo] = [:]
    private let log: EventLog

    init(log: EventLog) {
        self.log = log
        super.init()
    }

    func start() {
        if central == nil {
            // 生成した時点でBluetooth権限ダイアログが出る（実験画面を開いた時だけにする）
            central = CBCentralManager(delegate: self, queue: .main)
            log.add("BLEスキャン準備中（Bluetoothの状態待ち）")
        } else if central?.state == .poweredOn && !isScanning {
            beginScan()
        }
    }

    func stop() {
        central?.stopScan()
        if isScanning {
            isScanning = false
            log.add("BLEスキャン停止（発見 \(peripherals.count) 件）")
        }
    }

    private func beginScan() {
        guard let central, central.state == .poweredOn, !isScanning else { return }
        seen.removeAll()
        peripherals = []
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        isScanning = true
        log.add("BLEスキャン開始（全サービス対象）")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: bluetoothState = "ON"
        case .poweredOff: bluetoothState = "OFF"
        case .unauthorized: bluetoothState = "権限なし"
        case .unsupported: bluetoothState = "非対応"
        case .resetting: bluetoothState = "リセット中"
        case .unknown: bluetoothState = "不明"
        @unknown default: bluetoothState = "不明"
        }
        log.add("Bluetooth状態: \(bluetoothState)")
        if central.state == .poweredOn {
            beginScan()
        } else {
            isScanning = false
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
            ?? "（名前なし）"
        let isNew = seen[peripheral.identifier] == nil
        seen[peripheral.identifier] = BLEPeripheralInfo(id: peripheral.identifier,
                                                        name: name, rssi: RSSI.intValue)
        peripherals = seen.values.sorted { $0.rssi > $1.rssi }
        if isNew {
            log.add("BLE発見: \(name) (RSSI \(RSSI.intValue))")
        }
    }
}

/// Wiiリモコン到達実験の画面。
/// あらゆる公開APIの経路（BLEスキャン / GameController探索）を実際に動かし、
/// 結果をログで見えるようにするのが目的。
struct WiiExperimentView: View {
    @ObservedObject var engine: RelayEngine
    @ObservedObject var log: EventLog
    @StateObject private var scanner: BLEScanner

    init(engine: RelayEngine) {
        _engine = ObservedObject(wrappedValue: engine)
        _log = ObservedObject(wrappedValue: engine.eventLog)
        _scanner = StateObject(wrappedValue: BLEScanner(log: engine.eventLog))
    }

    var body: some View {
        List {
            Section("この実験について") {
                Text("WiiリモコンはBluetooth Classic専用でBLEの電波を出さないため、下のBLEスキャンには原理的に現れません。ペアリングはiOSの「設定」からしかできず、iOSにはClassic HIDの受け口がありません。")
                    .font(.footnote)
                Text("もし何らかの経路でコントローラがGameControllerに繋がれば、中継は自動でそれを拾います（下の欄とログに出ます）。それが起きたら突破です。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("GameController") {
                HStack {
                    Image(systemName: engine.controllerConnected ? "gamecontroller.fill" : "gamecontroller")
                        .foregroundStyle(engine.controllerConnected ? .green : .secondary)
                    if engine.controllerConnected {
                        Text(engine.controllerName.isEmpty ? "接続済み" : engine.controllerName)
                    } else {
                        Text("未接続")
                            .foregroundStyle(.secondary)
                    }
                }
                Button("コントローラ探索を開始") {
                    GCController.startWirelessControllerDiscovery {}
                    log.add("GameController無線探索を開始")
                }
            }

            Section("BLEスキャン") {
                HStack {
                    Text("Bluetooth")
                    Spacer()
                    Text(scanner.bluetoothState)
                        .foregroundStyle(.secondary)
                }
                Button(scanner.isScanning ? "スキャン停止" : "スキャン開始") {
                    if scanner.isScanning { scanner.stop() } else { scanner.start() }
                }
                if scanner.peripherals.isEmpty {
                    Text("まだ何も見つかっていません")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(scanner.peripherals) { p in
                        HStack {
                            Text(p.name)
                            Spacer()
                            Text("\(p.rssi) dBm")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }

            Section("イベントログ") {
                if log.entries.isEmpty {
                    Text("—")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(log.entries) { entry in
                        Text(entry.text)
                            .font(.caption.monospaced())
                    }
                }
            }
        }
        .navigationTitle("Wiiリモコン実験")
        .onAppear { scanner.start() }
        .onDisappear { scanner.stop() }
    }
}
