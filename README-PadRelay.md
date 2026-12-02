# PadRelay

iPhoneにペアリングしたゲームコントローラの入力を、Wi-Fi経由で ESP32 LCD Games（統合版ファーム、ゲームモード）に中継する専用アプリ。

- 対応コントローラ: iOSにペアリングできるもの全般（Switch Proコントローラ、Joy-Con、DualSense、DualShock、Xboxコントローラ等、GameControllerフレームワークの extendedGamepad / microGamepad）
- 送信先: `ws://<host>/ws`（主経路）→ ダメなら `GET /btn?k=<name>&v=<1|0>`（予備経路）。ファームのWebパッドと同一プロトコル
- ホスト既定値: `192.168.11.35`（`games.local` でも可、アプリ内で変更・保存可能）

## ボタン対応

| コントローラ | 送信名 | WSコード |
|---|---|---|
| 十字キー | up / down / left / right | u / d / l / r |
| A / B / X / Y | a / b / x / y | a / b / x / y |
| メニュー | start | t |
| オプション（無い場合は左スティック押し込み） | select | e |
| L / R（肩・トリガー） | x / y | x / y |

斜め入力は2方向同時送信。押す・離すの両方を送ります。

※ ファームのゲーム側で実際に効くのは up/down/left/right/select/start/a/b の8ボタンです。x/y はWebパッドにもあるボタンで、現行ゲーム側では未消費です。

## Wiiリモコン実験画面

「理論的には無理でも、実機で全部試して目で確認したい」という要望で付けた実験画面です。

- **BLEスキャン**: CoreBluetooth で全サービス対象のスキャンを実行し、見つけた周辺機器を名前＋RSSI付きでライブ表示します。Wiiリモコンは Bluetooth Classic 専用で BLE アドバタイズを出さないため、この一覧には原理的に現れません。逆に、周囲のBLE機器が出れば「スキャンは本当に動いている」証明になります。
- **GameController探索**: 探索の開始と接続状態を表示。何らかの経路でコントローラが GameController に繋がれば、上の中継が自動でそれを拾います。
- **イベントログ**: スキャン開始・BLE発見・コントローラ接続/切断・ESP接続などを時刻付きで記録します。

正直な見込み: Wiiリモコンはこの実験でも見つからないはずです（iOSには Classic HID の受け口が無く、ペアリングは iOS 設定経由のみで、その先も GameController には出てきません）。もし実験画面の GameController 欄に Wiiリモコンが「接続済み」で出て入力が中継されたら、それが突破です。

## インストール（LiveContainer）

1. Release から `PadRelay-unsigned.ipa` をダウンロード
2. LiveContainer にIPAをインポートして実行（未署名IPA。署名は LiveContainer / SideStore 側で行われます）
3. コントローラを iPhone の Bluetooth 設定でペアリング
4. ESP と同じ Wi-Fi に接続し、アプリで「接続」
5. ローカルネットワーク許可ダイアログが出たら許可

- Bundle ID: `com.kakuei.padrelay` / iOS 17+ / v1.0

（ビルドメモ: GitHub の macOS ランナーが確保できないまま失敗することがある。その場合は再プッシュで再試行する。）
