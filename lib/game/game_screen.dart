import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'models.dart';
import 'board_painter.dart';

/// エアホッケーの画面全体。
/// ゲームループ・入力・物理・CPU・スコア管理をここで行う。
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  // ----- 調整用の定数 -----
  static const int winningScore = 7; // この点数で勝ち
  static const double aspect = 0.6; // コートの縦横比（幅 / 高さ）

  // ----- ゲームループ -----
  late final Ticker _ticker; // 毎フレーム呼ばれるタイマー
  Duration _lastElapsed = Duration.zero; // 前回フレームの経過時間

  // ----- コートのサイズ（画面に合わせて決まる） -----
  Size _board = Size.zero;
  double get _goalWidth => _board.width * 0.36;

  // ----- ゲームの登場物 -----
  late Puck _puck;
  late Paddle _player;
  late Paddle _cpu;
  Offset? _playerTarget; // ドラッグ中の指の位置（追従先）

  // ----- スコアと状態 -----
  int _playerScore = 0;
  int _cpuScore = 0;
  GameState _state = GameState.ready;

  double _stuckTime = 0; // パックがほとんど動いていない継続時間（秒）
  Offset _stuckRefPos = Offset.zero; // 膠着判定の基準となる位置

  final _random = Random();

  @override
  void initState() {
    super.initState();
    // ループを開始する。中身は _onTick。
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // =========================================================
  // 初期化まわり
  // =========================================================

  /// コートサイズが決まった／変わったときに登場物を作り直す。
  void _setupForBoard(Size size) {
    final bool firstTime = _board == Size.zero;

    if (!firstTime) {
      // 既にプレイ中なら、位置を新サイズに合わせて拡大縮小する
      // （ウィンドウサイズ変更でスコアが消えないようにするため）。
      _rescale(_board, size);
      _board = size;
      return;
    }

    _board = size;
    final double paddleR = size.width * 0.085;
    final double puckR = size.width * 0.055;

    _player = Paddle(
      position: Offset(size.width / 2, size.height * 0.8),
      radius: paddleR,
    );
    _cpu = Paddle(
      position: Offset(size.width / 2, size.height * 0.2),
      radius: paddleR,
    );
    _puck = Puck(
      position: Offset(size.width / 2, size.height / 2),
      velocity: Offset.zero,
      radius: puckR,
    );
  }

  /// 旧サイズ→新サイズの比率で、すべての位置・半径を拡大縮小する。
  void _rescale(Size oldSize, Size newSize) {
    double sx = newSize.width / oldSize.width;
    double sy = newSize.height / oldSize.height;
    Offset scaleOffset(Offset o) => Offset(o.dx * sx, o.dy * sy);

    _player.position = scaleOffset(_player.position);
    _cpu.position = scaleOffset(_cpu.position);
    _puck.position = scaleOffset(_puck.position);
    _puck.velocity = scaleOffset(_puck.velocity);

    final double r = newSize.width * 0.085;
    _player.radius = r;
    _cpu.radius = r;
    _puck.radius = newSize.width * 0.055;
    if (_playerTarget != null) _playerTarget = scaleOffset(_playerTarget!);
  }

  /// パックをコート中央に戻す。引数の向きへ軽く打ち出す。
  /// dir = -1 で上（CPU側）へ、+1 で下（プレイヤー側）へ。
  void _resetPuck(int dir) {
    _puck.position = Offset(_board.width / 2, _board.height / 2);
    // 左右はランダム、上下は得点された側へ向ける
    final double vx = (_random.nextDouble() - 0.5) * _board.width * 0.6;
    final double vy = dir * _board.height * 0.45;
    _puck.velocity = Offset(vx, vy);

    // 膠着判定の基準もリセットしておく。
    _stuckRefPos = _puck.position;
    _stuckTime = 0;
  }

  // =========================================================
  // ゲームループ本体
  // =========================================================

  void _onTick(Duration elapsed) {
    // 前フレームからの経過秒数（dt）を求める。
    double dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;

    // タブが裏に回ったときなどに dt が大きくなりすぎるのを防ぐ。
    if (dt <= 0 || dt > 0.05) dt = 1 / 60;

    if (_state == GameState.playing) {
      _updatePlayer(dt);
      _updateCpu(dt);
      _updatePuck(dt);
      _handlePaddleHit(_player);
      _handlePaddleHit(_cpu);
      _checkGoals();
    }

    // 画面を描き直す。
    setState(() {});
  }

  // =========================================================
  // プレイヤーの更新
  // =========================================================

  /// 指の位置（_playerTarget）へパドルを移動させ、速度を記録する。
  void _updatePlayer(double dt) {
    if (_playerTarget == null) {
      _player.velocity = Offset.zero;
      return;
    }
    final Offset prev = _player.position;
    // プレイヤーは下半分だけ動ける。
    _player.position = _clampToRegion(_playerTarget!, isPlayerSide: true);
    _player.velocity = (_player.position - prev) / dt;
  }

  // =========================================================
  // CPUの更新（簡単な追従AI）
  // =========================================================

  void _updateCpu(double dt) {
    // パックが上半分（CPU陣地）にあるときは取りに行く。
    // それ以外は自陣の定位置（ホーム）に戻って守る。
    final Offset home = Offset(_board.width / 2, _board.height * 0.2);

    // 狙う位置：パックの中心ではなく「CPUゴール側（上）に回り込んだ点」。
    // こうすると常にパックの上から当てられるので、パックを下（プレイヤー側）へ
    // 弾き返せて、隅に押し付けて止まってしまう現象を防げる。
    final double behindOffset = (_cpu.radius + _puck.radius) * 0.9;
    final double topMargin = behindOffset + _cpu.radius;

    // 攻めに行く条件：パックが自陣（上半分）にあり、かつ上端ギリギリでない
    // （＝パックの裏に回り込める余地がある）こと。
    // 上端に張り付いている時に無理に取りに行くと押し付けの原因になるため、
    // その場合は自陣へ戻って守る。
    final bool canAttack = _puck.position.dy < _board.height / 2 &&
        _puck.position.dy > topMargin;
    final Offset target = canAttack
        ? Offset(_puck.position.dx, _puck.position.dy - behindOffset)
        : home;

    // 1フレームで動ける距離には上限を設ける（強すぎないように）。
    final double maxStep = _board.height * 0.9 * dt;
    final Offset toTarget = target - _cpu.position;
    final double dist = toTarget.distance;

    final Offset prev = _cpu.position;
    final Offset next = (dist <= maxStep || dist == 0)
        ? target
        : _cpu.position + toTarget / dist * maxStep;

    _cpu.position = _clampToRegion(next, isPlayerSide: false);
    _cpu.velocity = (_cpu.position - prev) / dt;
  }

  // =========================================================
  // パックの更新（移動・壁の跳ね返り）
  // =========================================================

  void _updatePuck(double dt) {
    // 位置を速度ぶん進める。
    _puck.position += _puck.velocity * dt;

    // 摩擦でほんの少し減速させる（空気抵抗のイメージ）。
    _puck.velocity *= 0.999;

    // 速すぎないよう最高速度を制限する。
    final double maxSpeed = _board.height * 1.8;
    if (_puck.velocity.distance > maxSpeed) {
      _puck.velocity = _puck.velocity / _puck.velocity.distance * maxSpeed;
    }

    _bounceOffWalls();
    _rescueIfStuck(dt);
  }

  /// パックが「ほとんど移動していない」状態が続いたら膠着とみなし、
  /// 盤面中央を挟んだ反対側（点対称の位置）へ移動させて再開する。
  ///
  /// ※速度ではなく「実際に動いた距離」で判定する点がポイント。
  ///   壁とパドルに挟まれてその場で震えていても検知できる。
  void _rescueIfStuck(double dt) {
    _stuckTime += dt;

    // 基準位置から十分に離れたら「動いている」とみなし、基準を更新。
    final double moved = (_puck.position - _stuckRefPos).distance;
    if (moved > _puck.radius * 2.5) {
      _stuckRefPos = _puck.position;
      _stuckTime = 0;
      return;
    }

    // 0.8秒ほとんど動かなければ膠着と判断して反対側へ移動。
    if (_stuckTime > 0.8) {
      _relocateToOppositeSide();
      _stuckRefPos = _puck.position;
      _stuckTime = 0;
    }
  }

  /// パックを盤面中央を挟んだ反対側へ移動し、中央へ向けて軽く打ち出す。
  void _relocateToOppositeSide() {
    final double cx = _board.width / 2;
    final double cy = _board.height / 2;
    final double r = _puck.radius;

    // 中央を挟んで点対称の位置（壁の内側に収める）。
    final double nx = (2 * cx - _puck.position.dx).clamp(r, _board.width - r);
    final double ny = (2 * cy - _puck.position.dy).clamp(r, _board.height - r);
    _puck.position = Offset(nx, ny);

    // 中央へ向けて打ち出して試合を再開させる。
    final Offset toCenter = Offset(cx, cy) - _puck.position;
    final double d = toCenter.distance;
    _puck.velocity = d > 0
        ? toCenter / d * _board.height * 0.4
        : Offset(0, _board.height * 0.4);
  }

  /// 左右の壁と、ゴール以外の上下の壁で跳ね返らせる。
  void _bounceOffWalls() {
    final double r = _puck.radius;
    final double w = _board.width;
    final double h = _board.height;

    // 左右の壁
    if (_puck.position.dx < r) {
      _puck.position = Offset(r, _puck.position.dy);
      _puck.velocity = Offset(_puck.velocity.dx.abs(), _puck.velocity.dy);
    } else if (_puck.position.dx > w - r) {
      _puck.position = Offset(w - r, _puck.position.dy);
      _puck.velocity = Offset(-_puck.velocity.dx.abs(), _puck.velocity.dy);
    }

    // ゴールの開口部の範囲（この範囲はパックが通り抜けられる）
    final double goalLeft = (w - _goalWidth) / 2;
    final double goalRight = goalLeft + _goalWidth;
    final bool inGoalX =
        _puck.position.dx > goalLeft && _puck.position.dx < goalRight;

    // 上の壁（ゴール開口部以外で跳ね返る）
    if (_puck.position.dy < r && !inGoalX) {
      _puck.position = Offset(_puck.position.dx, r);
      _puck.velocity = Offset(_puck.velocity.dx, _puck.velocity.dy.abs());
    }
    // 下の壁（ゴール開口部以外で跳ね返る）
    if (_puck.position.dy > h - r && !inGoalX) {
      _puck.position = Offset(_puck.position.dx, h - r);
      _puck.velocity = Offset(_puck.velocity.dx, -_puck.velocity.dy.abs());
    }
  }

  // =========================================================
  // パドルとパックの衝突
  // =========================================================

  /// 円どうしの当たり判定。重なっていたら押し出して跳ね返す。
  void _handlePaddleHit(Paddle paddle) {
    final Offset diff = _puck.position - paddle.position;
    final double dist = diff.distance;
    final double minDist = _puck.radius + paddle.radius;

    if (dist >= minDist || dist == 0) return; // 当たっていない

    // 衝突した方向の単位ベクトル（法線）。
    final Offset normal = diff / dist;

    // パックがパドルにめり込まないよう、外側へ押し出す。
    _puck.position = paddle.position + normal * minDist;

    // 速度の法線成分を反転して跳ね返す（鏡のような反射）。
    final double vDotN =
        _puck.velocity.dx * normal.dx + _puck.velocity.dy * normal.dy;
    if (vDotN < 0) {
      _puck.velocity -= normal * (2 * vDotN);
    }

    // パドル自身の動きをパックに伝える（強く振ると速く飛ぶ）。
    _puck.velocity += paddle.velocity * 0.5;

    // 当たった後が遅すぎると止まって見えるので最低速度を保証する。
    final double minSpeed = _board.height * 0.5;
    if (_puck.velocity.distance < minSpeed) {
      _puck.velocity = normal * minSpeed;
    }
  }

  // =========================================================
  // ゴール判定
  // =========================================================

  void _checkGoals() {
    // パックが上の外（CPUゴール）に出たらプレイヤーの得点。
    if (_puck.position.dy < -_puck.radius) {
      _playerScore++;
      _afterGoal(scoredByPlayer: true);
    }
    // パックが下の外（プレイヤーゴール）に出たらCPUの得点。
    else if (_puck.position.dy > _board.height + _puck.radius) {
      _cpuScore++;
      _afterGoal(scoredByPlayer: false);
    }
  }

  /// 得点後の処理。勝敗チェックとパックのリセットを行う。
  void _afterGoal({required bool scoredByPlayer}) {
    if (_playerScore >= winningScore || _cpuScore >= winningScore) {
      _state = GameState.gameOver;
      _puck.velocity = Offset.zero;
      return;
    }
    // 得点された側（負けた側）へ向けてサーブする。
    _resetPuck(scoredByPlayer ? 1 : -1);
  }

  // =========================================================
  // 補助：パドルを自陣に制限する
  // =========================================================

  /// パドルが動ける範囲（壁の内側・自陣のみ）に座標を収める。
  Offset _clampToRegion(Offset pos, {required bool isPlayerSide}) {
    final double r = _player.radius; // 両パドル同じ半径
    final double w = _board.width;
    final double h = _board.height;

    final double x = pos.dx.clamp(r, w - r);
    final double y = isPlayerSide
        ? pos.dy.clamp(h / 2 + r, h - r) // 下半分
        : pos.dy.clamp(r, h / 2 - r); // 上半分
    return Offset(x, y);
  }

  // =========================================================
  // 入力（ドラッグ）
  // =========================================================

  void _onPanStart(DragStartDetails d) {
    _playerTarget = d.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _playerTarget = d.localPosition;
  }

  void _onPanEnd(DragEndDetails d) {
    _playerTarget = null; // 指を離したら追従をやめる
  }

  // =========================================================
  // ゲーム開始・再開
  // =========================================================

  void _startGame() {
    setState(() {
      _playerScore = 0;
      _cpuScore = 0;
      _state = GameState.playing;
      _player.position = Offset(_board.width / 2, _board.height * 0.8);
      _cpu.position = Offset(_board.width / 2, _board.height * 0.2);
      _playerTarget = null;
      _resetPuck(_random.nextBool() ? 1 : -1);
    });
  }

  // =========================================================
  // 画面の組み立て
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B132B),
      body: SafeArea(
        child: Column(
          children: [
            _buildScore('CPU', _cpuScore, const Color(0xFFE74C3C)),
            Expanded(child: _buildBoardArea()),
            _buildScore('あなた', _playerScore, const Color(0xFF3498DB)),
          ],
        ),
      ),
    );
  }

  /// 上下に置くスコア表示。
  Widget _buildScore(String label, int score, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          Text(
            '$score',
            style: TextStyle(
              color: color,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// コート本体と、その上に重ねるオーバーレイ（スタート／結果）。
  Widget _buildBoardArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 利用できる範囲に、縦横比を保ったコートを収める。
        double bw = constraints.maxWidth;
        double bh = bw / aspect;
        if (bh > constraints.maxHeight) {
          bh = constraints.maxHeight;
          bw = bh * aspect;
        }
        final size = Size(bw, bh);

        // サイズが決まった／変わったら登場物を用意する。
        if (_board != size) _setupForBoard(size);

        return Center(
          child: SizedBox(
            width: bw,
            height: bh,
            child: Stack(
              children: [
                // コートの描画＋ドラッグ操作
                GestureDetector(
                  onPanStart: _onPanStart,
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  child: CustomPaint(
                    size: size,
                    painter: BoardPainter(
                      puck: _puck,
                      player: _player,
                      cpu: _cpu,
                      goalWidth: _goalWidth,
                    ),
                  ),
                ),
                // スタート画面・結果画面のオーバーレイ
                if (_state != GameState.playing) _buildOverlay(),
              ],
            ),
          ),
        );
      },
    );
  }

  /// スタート前・ゲーム終了後に表示する半透明オーバーレイ。
  Widget _buildOverlay() {
    final bool isReady = _state == GameState.ready;
    final bool playerWon = _playerScore > _cpuScore;

    final String title = isReady
        ? 'エアホッケー'
        : (playerWon ? 'あなたの勝ち！' : 'CPUの勝ち…');
    final String buttonText = isReady ? 'Start Game' : 'Restart';

    return Container(
      color: Colors.black.withValues(alpha: 0.6),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _startGame,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3498DB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            ),
            child: Text(buttonText, style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
