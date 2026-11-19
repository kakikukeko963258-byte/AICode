import SwiftUI

/// ESPMonitor
/// ESP32 Agent ボードの状態監視アプリ（BLE の status / net 特性だけを使う監視専用）。
@main
struct ESPMonitorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
