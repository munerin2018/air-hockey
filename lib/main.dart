import 'package:flutter/material.dart';
import 'game/game_screen.dart';

/// アプリの入口。ここからエアホッケー画面を起動する。
void main() {
  runApp(const AirHockeyApp());
}

/// アプリ全体の設定（テーマなど）をまとめるルートウィジェット。
class AirHockeyApp extends StatelessWidget {
  const AirHockeyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'エアホッケー',
      debugShowCheckedModeBanner: false, // 右上の DEBUG 帯を消す
      theme: ThemeData(useMaterial3: true),
      home: const GameScreen(), // メイン画面
    );
  }
}
