import 'package:flutter/material.dart';
import 'models.dart';

/// コート・ゴール・中央線・パドル・パックを描画する担当。
/// CustomPaint から呼ばれ、毎フレーム画面を描き直す。
class BoardPainter extends CustomPainter {
  final Puck puck;
  final Paddle player;
  final Paddle cpu;
  final double goalWidth; // ゴールの開口部の幅

  BoardPainter({
    required this.puck,
    required this.player,
    required this.cpu,
    required this.goalWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawCourt(canvas, size); // 背景のコート
    _drawCenterLine(canvas, size); // 中央のライン
    _drawCenterCircle(canvas, size); // 中央のサークル
    _drawGoals(canvas, size); // 上下のゴール
    _drawPaddle(canvas, cpu, const Color(0xFFE74C3C)); // CPUパドル（赤）
    _drawPaddle(canvas, player, const Color(0xFF3498DB)); // プレイヤーパドル（青）
    _drawPuck(canvas); // パック（最後に描いて一番手前に）
  }

  /// コートの下地を塗る。
  void _drawCourt(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..color = const Color(0xFF14213D); // 濃い紺色
    canvas.drawRect(rect, paint);
  }

  /// コート中央の横線を引く。
  void _drawCenterLine(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2;
    final y = size.height / 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }

  /// 中央のサークルを描く。
  void _drawCenterCircle(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * 0.18, paint);
  }

  /// 上（CPU側）と下（プレイヤー側）のゴールを描く。
  void _drawGoals(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6;
    final left = (size.width - goalWidth) / 2;
    final right = left + goalWidth;
    // 上のゴールライン
    canvas.drawLine(Offset(left, 3), Offset(right, 3), paint);
    // 下のゴールライン
    canvas.drawLine(
      Offset(left, size.height - 3),
      Offset(right, size.height - 3),
      paint,
    );
  }

  /// パドルを1つ描く（影付きの円）。
  void _drawPaddle(Canvas canvas, Paddle paddle, Color color) {
    // 外側の濃い縁
    canvas.drawCircle(
      paddle.position,
      paddle.radius,
      Paint()..color = color.withValues(alpha: 0.9),
    );
    // 内側の小さな円（取っ手のような見た目）
    canvas.drawCircle(
      paddle.position,
      paddle.radius * 0.55,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  /// パックを描く。
  void _drawPuck(Canvas canvas) {
    canvas.drawCircle(
      puck.position,
      puck.radius,
      Paint()..color = const Color(0xFFF1C40F), // 黄色
    );
  }

  // ゲームの状態は毎フレーム変わるので、常に描き直す。
  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
