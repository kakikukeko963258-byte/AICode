import SwiftUI

/// PadRelay: コントローラ入力を ESP32 LCD Games へ中継するだけの最小UI
struct ContentView: View {
    @StateObject private var engine = RelayEngine()

    var body: some View {
        NavigationStack {
            List {
                Section("コントローラ") {
                    HStack {
                        Image(systemName: engine.controllerConnected ? "gamecontroller.fill" : "gamecontroller")
                            .foregroundStyle(engine.controllerConnected ? .green : .secondary)
                        if engine.controllerConnected {
                            Text(engine.controllerName.isEmpty ? "接続済み" : engine.controllerName)
                        } else {
                            Text("未接続（iOSにペアリングしてください）")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    NavigationLink {
                        WiiExperimentView(engine: engine)
                    } label: {
                        Label("Wiiリモコン実験（BLEスキャン＋ログ）", systemImage: "wave.3.right")
                    }
                }
                Section("ESP32 LCD Games") {
                    HStack {
                        Text("ホスト")
                        Spacer()
                        TextField("192.168.11.35", text: $engine.host)
                            .multilineTextAlignment(.trailing)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(.decimalPad)
                    }
                    HStack {
                        Circle()
                            .fill(engine.espConnected ? Color.green : (engine.transportState == "未接続" ? Color.gray : Color.orange))
                            .frame(width: 10, height: 10)
                        Text(engine.transportState)
                        Spacer()
                        Button(engine.transportState == "未接続" ? "接続" : "切断") {
                            engine.toggleConnection()
                        }
                        .buttonStyle(.bordered)
                    }
                    Text("ゲームモードのポート80に接続します（games.local でも可）。接続中は画面はスリープしません。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("現在の入力") {
                    if engine.pressedNames.isEmpty {
                        Text("—").foregroundStyle(.secondary)
                    } else {
                        Text(engine.pressedNames.joined(separator: "  ").uppercased())
                            .font(.body.monospaced())
                    }
                }
            }
            .navigationTitle("PadRelay")
        }
    }
}
