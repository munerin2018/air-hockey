# エアホッケー (Air Hockey)

Flutter（Web）で作った、ブラウザで遊べるエアホッケーゲームです。
青いパドルをドラッグして黄色いパックを弾き、CPUと対戦します。先に **7点** 取った方が勝ち。

![Flutter](https://img.shields.io/badge/Flutter-3.29-blue) ![Dart](https://img.shields.io/badge/Dart-3.7-blue)

---

## 🎮 遊び方（かんたん）

1. 下の「動かし方」でアプリを起動する
2. スタート画面で **Start Game** を押す
3. **青いパドルをドラッグ**してパックを相手ゴールへ
4. 先に7点で勝ち。**Restart** で再戦

> くわしい操作・ルールは [`docs/how_to_play.md`](docs/how_to_play.md) を参照。

---

## 🚀 動かし方（セットアップ）

### 前提
- [Flutter SDK](https://docs.flutter.dev/get-started/install)（3.29 以降）がインストール済みであること
  - 確認: `flutter --version`

### 手順
```bash
# 1. このリポジトリを取得
git clone <このリポジトリのURL>
cd エアホッケー

# 2. 依存パッケージを取得
flutter pub get

# 3. Chrome で起動
flutter run -d chrome
```

Windowsなら **`run.bat` をダブルクリック** するだけでも起動できます。

---

## 📂 どのファイルを開けばいい？（ファイル構成）

迷ったら **`lib/game/game_screen.dart`** を開けばゲームの中身がほぼ分かります。

| ファイル | 役割 | こんな時に開く |
|----------|------|----------------|
| `lib/main.dart` | アプリの入口 | アプリ全体の設定・テーマを変えたい |
| `lib/game/game_screen.dart` | **ゲーム本体**（ループ・操作・物理・CPU・スコア） | 動き・難易度・ルールを調整したい |
| `lib/game/board_painter.dart` | 画面の描画（コート・パドル・パック） | 見た目・色・サイズを変えたい |
| `lib/game/models.dart` | データ定義（パック・パドル・状態） | データ構造を確認したい |
| `pubspec.yaml` | パッケージ・依存関係の設定 | ライブラリやアプリ名を変えたい |
| `web/index.html` | Web用のページ雛形 | ブラウザ表示まわりを調整したい |
| `run.bat` | 起動用バッチ（Windows） | ダブルクリックで起動したい |
| `test/widget_test.dart` | 自動テスト | テストを追加・実行したい |

### ドキュメント（`docs/`）
| ファイル | 内容 |
|----------|------|
| [`docs/specification.md`](docs/specification.md) | **仕様書**（全体仕様・設計・パラメータ） |
| [`docs/how_to_play.md`](docs/how_to_play.md) | 操作方法・遊び方 |
| [`docs/game_design.md`](docs/game_design.md) | ゲーム設計（コンセプト） |
| [`docs/roadmap.md`](docs/roadmap.md) | 開発ロードマップ |
| [`docs/task.md`](docs/task.md) | 進捗管理 |
| [`docs/ui_design.md`](docs/ui_design.md) | UI設計 |

---

## 🛠 技術スタック
- 言語: **Dart**
- フレームワーク: **Flutter**（Web）
- 物理・描画: 標準の `CustomPaint` + `Ticker`（外部ライブラリなし）

---

## 📜 ライセンス
個人開発・学習用プロジェクトです。
