import Foundation
import GameController
import UIKit

/// PadRelay: iOSにペアリングされたコントローラの入力を、ESP32 LCD Games
/// （統合版ファームのゲームモード、ポート80）のWebパッドプロトコルで中継する。
///
/// プロトコルはファームのWebパッド（games_main.cpp の PAD_PAGE JS）と完全同一:
/// - 主経路: WebSocket ws://<host>/ws へ「<コード><1|0>」の2文字テキストを送る
///   コード: u=up d=down l=left r=right e=select t=start a b x y
/// - 予備経路: WSが開いていない/送れない時は GET /btn?k=<name>&v=<1|0>
///   name: up down left right select start a b x y
/// ファーム側で実際に消費されるのは up/down/left/right/select/start/a/b の8ボタン
/// （webButtons は8ビット）。x/y はWebパッド画面にも存在し同じ形式で送るが、
/// 現行のゲーム側ファームでは未消費（YouTube側で使用）。
@MainActor
final class RelayEngine: ObservableObject {
    @Published var controllerConnected = false
    @Published var controllerName = ""
    @Published var espConnected = false          // WSが開いているか
    @Published var transportState = "未接続"       // UI表示用
    @Published var pressedNames: [String] = []     // 押下中ボタンの表示用リードアウト
    let eventLog = EventLog()                      // 実験画面と共有するイベントログ
    @Published var host: String {
        didSet { UserDefaults.standard.set(host, forKey: "padrelay.host") }
    }

    private var wsTask: URLSessionWebSocketTask?
    private var session: URLSession = .shared
    private var wantConnected = false
    private var reconnectWork: DispatchWorkItem?
    private var state: [String: Bool] = [:]       // name -> pressed（重複送信防止、WebパッドJSと同じ）
    private var observers: [NSObjectProtocol] = []

    init() {
        host = UserDefaults.standard.string(forKey: "padrelay.host") ?? "192.168.11.35"
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
            if let c = note.object as? GCController { Task { @MainActor in self?.attach(c) } }
        })
        observers.append(nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] note in
            if let c = note.object as? GCController { Task { @MainActor in self?.detach(c) } }
        })
        GCController.startWirelessControllerDiscovery {}
        eventLog.add("GameController監視を開始")
        for c in GCController.controllers() { attach(c) }
    }

    // MARK: - Controller

    private func attach(_ controller: GCController) {
        controllerConnected = true
        controllerName = controller.vendorName ?? "コントローラ"
        eventLog.add("コントローラ接続: \(controllerName)")
        if let pad = controller.extendedGamepad {
            bindExtended(pad)
        } else if let micro = controller.microGamepad {
            micro.reportsAbsoluteValues = true
            bindMicro(micro)
        }
    }

    private func detach(_ controller: GCController) {
        eventLog.add("コントローラ切断: \(controller.vendorName ?? "コントローラ")")
        // 接続が切れたら全ボタンを離したことにする（押しっぱなし事故防止）
        for name in Array(state.keys) { setButton(name, pressed: false, force: true) }
        if GCController.controllers().isEmpty {
            controllerConnected = false
            controllerName = ""
        }
    }

    private func bind(_ button: GCControllerButtonInput?, name: String) {
        button?.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.setButton(name, pressed: pressed) }
        }
    }

    private func bindExtended(_ pad: GCExtendedGamepad) {
        bind(pad.dpad.up, name: "up")
        bind(pad.dpad.down, name: "down")
        bind(pad.dpad.left, name: "left")
        bind(pad.dpad.right, name: "right")
        bind(pad.buttonA, name: "a")
        bind(pad.buttonB, name: "b")
        bind(pad.buttonX, name: "x")
        bind(pad.buttonY, name: "y")
        bind(pad.buttonMenu, name: "start")
        if pad.buttonOptions != nil {
            bind(pad.buttonOptions, name: "select")
        } else {
            // Optionsが無いコントローラでは左スティック押し込みをSELECT代わりにする
            bind(pad.leftThumbstickButton, name: "select")
        }
        // 肩ボタン: パッドにはL/Rが無いので X/Y に割り当てる（WebパッドのX/Yと同じ）
        bind(pad.leftShoulder, name: "x")
        bind(pad.rightShoulder, name: "y")
        bind(pad.leftTrigger, name: "x")
        bind(pad.rightTrigger, name: "y")
    }

    private func bindMicro(_ pad: GCMicroGamepad) {
        bind(pad.dpad.up, name: "up")
        bind(pad.dpad.down, name: "down")
        bind(pad.dpad.left, name: "left")
        bind(pad.dpad.right, name: "right")
        bind(pad.buttonA, name: "a")
        bind(pad.buttonMenu, name: "start")
    }

    // MARK: - ESP transport

    func toggleConnection() {
        if wantConnected { disconnectESP() } else { connectESP() }
    }

    func connectESP() {
        wantConnected = true
        transportState = "接続中…"
        eventLog.add("ESPへ接続開始: \(host)")
        openWS()
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func disconnectESP() {
        wantConnected = false
        reconnectWork?.cancel()
        for name in Array(state.keys) { setButton(name, pressed: false, force: true) }
        wsTask?.cancel(with: .normalClosure, reason: nil)
        wsTask = nil
        espConnected = false
        transportState = "未接続"
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func openWS() {
        guard wantConnected else { return }
        let h = host.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: "ws://\(h)/ws") else {
            transportState = "ホストが不正です"
            return
        }
        let task = session.webSocketTask(with: url)
        wsTask = task
        task.resume()
        // 接続確認: pingが返れば開通とみなす（URLSessionWebSocketTaskには
        // openコールバックが無いため）。失敗したらHTTP予備経路モードで続行。
        task.sendPing { [weak self] error in
            Task { @MainActor in
                guard let self, self.wantConnected else { return }
                if error == nil {
                    self.espConnected = true
                    self.transportState = "WS接続中"
                    self.eventLog.add("ESP WebSocket接続 OK")
                } else {
                    self.espConnected = false
                    self.transportState = "HTTP予備経路で送信中"
                    self.eventLog.add("ESP WebSocket不可 → HTTP予備経路で送信")
                    self.scheduleReconnect()
                }
            }
        }
        receiveLoop(task)
    }

    private func receiveLoop(_ task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success:
                    // ファームは画面フレーム（バイナリ）を流してくるが中継には不要なので読み捨てる
                    if self.wsTask == task { self.receiveLoop(task) }
                case .failure:
                    if self.wsTask == task {
                        self.espConnected = false
                        if self.wantConnected {
                            self.transportState = "HTTP予備経路で送信中"
                            self.scheduleReconnect()
                        }
                    }
                }
            }
        }
    }

    private func scheduleReconnect() {
        guard wantConnected else { return }
        reconnectWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in self?.openWS() }
        }
        reconnectWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: work)
    }

    // MARK: - Sending

    private static let codeForName: [String: String] = [
        "up": "u", "down": "d", "left": "l", "right": "r",
        "select": "e", "start": "t",
        "a": "a", "b": "b", "x": "x", "y": "y",
    ]

    func setButton(_ name: String, pressed: Bool, force: Bool = false) {
        if !force && state[name] == pressed { return }
        state[name] = pressed
        pressedNames = state.filter { $0.value }.map { $0.key }.sorted()
        guard wantConnected else { return }
        if espConnected, let task = wsTask, let code = Self.codeForName[name] {
            task.send(.string(code + (pressed ? "1" : "0"))) { [weak self] error in
                if error != nil {
                    Task { @MainActor in self?.sendHTTP(name: name, pressed: pressed) }
                }
            }
        } else {
            sendHTTP(name: name, pressed: pressed)
        }
    }

    private func sendHTTP(name: String, pressed: Bool) {
        let h = host.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: "http://\(h)/btn?k=\(name)&v=\(pressed ? 1 : 0)") else { return }
        session.dataTask(with: url) { _, _, _ in }.resume()
    }
}
