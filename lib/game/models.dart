import 'package:flutter/material.dart';

/// ゲームの進行状態を表す列挙型。
/// - ready    : スタート画面（まだ始まっていない）
/// - playing  : プレイ中
/// - gameOver : 勝敗が決まった
enum GameState { ready, playing, gameOver }

/// パック（打ち合うボール）の状態を表すクラス。
/// 位置と速度はすべて「コート内のピクセル座標」で持つ。
class Puck {
  Offset position; // 現在の中心位置
  Offset velocity; // 速度（1秒あたりに進むピクセル数）
  double radius; // 半径

  Puck({
    required this.position,
    required this.velocity,
    required this.radius,
  });
}

/// パドル（プレイヤー／CPUが操作する円盤）の状態を表すクラス。
class Paddle {
  Offset position; // 現在の中心位置
  Offset velocity; // 直近の動きから計算した速度（パックを弾く強さに使う）
  double radius; // 半径

  Paddle({
    required this.position,
    this.velocity = Offset.zero,
    required this.radius,
  });
}
