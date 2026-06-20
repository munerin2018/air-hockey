// エアホッケーの基本的な表示テスト。
import 'package:flutter_test/flutter_test.dart';

import 'package:air_hockey/main.dart';

void main() {
  testWidgets('スタート画面が表示される', (WidgetTester tester) async {
    // アプリを起動して1フレーム描画する。
    await tester.pumpWidget(const AirHockeyApp());
    await tester.pump();

    // スタート画面のタイトルとボタンが出ていることを確認する。
    expect(find.text('エアホッケー'), findsOneWidget);
    expect(find.text('Start Game'), findsOneWidget);
  });
}
