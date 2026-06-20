## 完了

* プロジェクト方向性の決定（エアホッケーへ変更）
* Flutter（Web）プロジェクトの初期化
* Phase 1: 基本構造（コート・パドル・パックの描画）
* Phase 2: 物理挙動（壁の跳ね返り・パドル衝突・弾き出し）
* Phase 3: 操作とロジック（ドラッグ操作・CPU追従AI・得点判定・スコア表示）
* スタート／結果オーバーレイ（開始・再開フロー）

## 作業中

* 動作確認・調整（ブラウザでのプレイ感の調整）

## 未着手

### Phase 4: ブラッシュアップ
* [ ] 効果音の実装
* [ ] Web版としての最適化
* [ ] 難易度調整（CPUの強さ）

## メモ
* 起動: `run.bat` をダブルクリック（または `flutter run -d chrome`）
* 主要コード:
  * `lib/main.dart` … 入口
  * `lib/game/game_screen.dart` … ゲーム本体（ループ・操作・物理・CPU・スコア）
  * `lib/game/board_painter.dart` … 描画
  * `lib/game/models.dart` … データ定義
