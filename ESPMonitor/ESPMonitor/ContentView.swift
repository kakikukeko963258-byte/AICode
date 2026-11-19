import SwiftUI

/// ESPMonitor: ESP32 Agent ボードの状態監視（監視専用。cmd / video には触らない）
struct ContentView: View {
    @StateObject private var monitor = BoardMonitor()
    @State private var showPass = false
    @State private var homeSSID = ""
    @State private var homePass = ""
    @State private var showAPConfirm = false
    @State private var showSTAConfirm = false

    var body: some View {
        NavigationStack {
            List {
                deviceSection
                statusSection
                networkSection
                if let msg = monitor.lastMessage {
                    Section("メッセージ") {
                        Text(msg).font(.footnote)
                    }
                }
            }
            .navigationTitle("ESPMonitor")
        }
        .alert("ホットスポット（AP）に戻しますか？", isPresented: $showAPConfirm) {
            Button("キャンセル", role: .cancel) {}
            Button("APに戻す", role: .destructive) { monitor.writeAPMode() }
        } message: {
            Text("ボードのWi-Fiがホットスポット（AP）モードで再起動します。書き込むと、このアプリとの接続が切れる場合があります。")
        }
        .alert("家のWi-Fiに接続しますか？", isPresented: $showSTAConfirm) {
            Button("キャンセル", role: .cancel) {}
            Button("接続する", role: .destructive) {
                monitor.writeSTAMode(ssid: homeSSID, pass: homePass)
            }
        } message: {
            Text("ボードが「\(homeSSID)」に接続するステーションモードで再起動します。書き込むと、このアプリとの接続が切れる場合があります。")
        }
    }

    // MARK: - 1. スキャン / 接続

    private var deviceSection: some View {
        Section("デバイス") {
            HStack {
                Text("接続状態")
                Spacer()
                Text(monitor.connectionText)
                    .foregroundStyle(.secondary)
            }
            if monitor.isConnected {
                Button("切断", role: .destructive) { monitor.disconnect() }
            } else {
                Button(monitor.isScanning ? "スキャンを停止" : "スキャンを開始") {
                    monitor.toggleScan()
                }
                if monitor.isScanning {
                    HStack {
                        ProgressView()
                        Text("「ESP32 Agent」を探しています…")
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(monitor.devices) { device in
                    Button {
                        monitor.connect(device)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(device.name).foregroundStyle(.primary)
                                Text("RSSI: \(device.rssi) dBm")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if !monitor.isScanning && monitor.devices.isEmpty {
                    Text("ボードの電源を入れて、iPhoneの近くでスキャンしてください")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - 2. 状態（status ...0003）

    private var statusSection: some View {
        Section("状態") {
            if let s = monitor.status {
                row("稼働時間", formatUptime(s.up))
                row("リセット理由", s.rst ?? "-")
                row("ヒープ", s.heap.map(formatBytes) ?? "-")
                row("PSRAM", s.psram.map(formatBytes) ?? "-")
                HStack {
                    Text("USB状態")
                    Spacer()
                    Circle().fill(usbColor(s.usb)).frame(width: 10, height: 10)
                    Text(usbLabel(s.usb)).foregroundStyle(.secondary)
                }
                row("ネットワーク", s.net ?? "-")
                row("IPアドレス", s.ip ?? "-")
                row("ステーション数/接続", s.sta.map(String.init) ?? "-")
                row("AirPlay状態", s.ap ?? "-")
                row("解像度", resolutionText(s))
                row("映像ビットレート", s.kbps.map { "\($0) kbps" } ?? "-")
                row("フレームレート", s.fps.map { String(format: "%.1f fps", $0) } ?? "-")
                row("BLEビットレート", s.ble?.kbps.map { "\($0) kbps" } ?? "-")
                row("BLEドロップ", s.ble?.drop.map(String.init) ?? "-")
                if let udp = s.udp {
                    row("UDPビットレート", udp.kbps.map { "\($0) kbps" } ?? "-")
                    row("UDPドロップ", udp.drop.map(String.init) ?? "-")
                }
            } else {
                Text("状態はまだ受信していません（接続すると約1秒ごとに更新されます）")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - 3. ネットワーク設定（net ...0005）

    private var networkSection: some View {
        Section("ネットワーク設定") {
            Button("現在の設定を読み込む") { monitor.readNet() }
                .disabled(!monitor.isConnected)
            if let net = monitor.netConfig {
                row("モード", net.mode ?? "-")
                row("SSID", net.ssid ?? "-")
                row("IPアドレス", net.ip ?? "-")
                HStack {
                    Text("パスワード")
                    Spacer()
                    Text(passText(net.pass))
                        .foregroundStyle(.secondary)
                    Button {
                        showPass.toggle()
                    } label: {
                        Image(systemName: showPass ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Text("「読み込む」を押すと現在の設定を表示します（初回はペアリングダイアログが出ます）")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            TextField("家のWi-FiのSSID", text: $homeSSID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            SecureField("家のWi-Fiのパスワード", text: $homePass)
            Button("家のWi-Fiに接続") { showSTAConfirm = true }
                .disabled(!monitor.isConnected || homeSSID.isEmpty)
            Button("ホットスポット（AP）に戻す", role: .destructive) { showAPConfirm = true }
                .disabled(!monitor.isConnected)
            Text("書き込むとボードがWi-Fiを再起動します。その際、このアプリとの接続が切れる場合があります。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 表示ヘルパー

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }

    private func passText(_ pass: String?) -> String {
        guard let pass = pass, !pass.isEmpty else { return "（なし）" }
        return showPass ? pass : "••••••••"
    }

    private func resolutionText(_ s: BoardStatus) -> String {
        if let w = s.w, let h = s.h { return "\(w) × \(h)" }
        return "-"
    }

    private func usbColor(_ usb: String?) -> Color {
        switch usb {
        case "ok": return .green
        case "asleep": return .orange
        case "off": return .red
        default: return .gray
        }
    }

    private func usbLabel(_ usb: String?) -> String {
        switch usb {
        case "ok": return "ok（接続中）"
        case "asleep": return "asleep（スリープ）"
        case "off": return "off（未接続）"
        default: return usb ?? "-"
        }
    }

    /// up（ミリ秒）を「1時間2分3秒」形式にする
    private func formatUptime(_ ms: Int64?) -> String {
        guard let ms = ms else { return "-" }
        let total = ms / 1000
        let h = total / 3600
        let m = (total % 3600) / 60
        let sec = total % 60
        if h > 0 { return "\(h)時間\(m)分\(sec)秒" }
        if m > 0 { return "\(m)分\(sec)秒" }
        return "\(sec)秒"
    }

    private func formatBytes(_ v: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(v), countStyle: .memory)
    }
}

#Preview {
    ContentView()
}
