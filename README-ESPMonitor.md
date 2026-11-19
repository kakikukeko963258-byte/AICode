# ESPMonitor

ESP32 Agent ボード（BLE peripheral 名 `ESP32 Agent XXXX`）の状態監視アプリ。監視専用で、ボードの操作コマンド（cmd）や映像（video）には触らない。

## 機能

- 「ESP32 Agent」で始まるデバイスをスキャンして一覧表示（名前＋RSSI）、タップで接続
- status 特性（`6e400001-a9e8-4b1b-9c39-6d6f8a3c0003`）を購読し、約1秒ごとに届くJSONを表示
  - 稼働時間、リセット理由、ヒープ、PSRAM、USB状態、ネットワーク、AirPlay/映像情報
- net 特性（`...0005`）の読み込み（mode / SSID / IP、パスワードはマスク表示＋表示切替。vtok は表示しない）
- net 特性への書き込み（確認アラート付き）
  - ホットスポット（AP）に戻す: `{"mode":"ap"}`
  - 家のWi-Fiに接続: `{"mode":"sta","ssid":"...","pass":"..."}`

## ビルド

GitHub Actions（`.github/workflows/build-espmonitor.yml`）で未署名 IPA をビルドする。
未署名なので、インストールには SideStore 等での再署名が必要。

- bundle id: `com.kakuei.espmonitor`
- バージョン: 1.0（Info.plist の CFBundleShortVersionString）
- iOS 17+
