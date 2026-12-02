import SwiftUI

/// PadRelay
/// iOSにペアリングされたゲームコントローラの入力を、Wi-Fi経由で
/// ESP32 LCD Games のWebパッドプロトコルに中継する専用アプリ。
@main
struct PadRelayApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
