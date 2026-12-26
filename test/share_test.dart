import 'dart:io';

import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFonts);

  /// Taps Share and returns the image handed to the share sheet and its text.
  Future<(Size, String)> share(WidgetTester tester, {required int teams}) async {
    tester.view.physicalSize = const Size(360, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final temp = Directory.systemTemp.createTempSync('share_test');
    addTearDown(() => temp.deleteSync(recursive: true));

    Map<Object?, Object?>? shared;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => temp.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        shared = call.arguments as Map<Object?, Object?>;
        return 'done';
      },
    );

    final vm = await startApp([sampleTournament(teams: teams, game: 'freefire')]);
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen()));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Share table'));
      for (var i = 0; i < 100 && shared == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Share table'), findsOneWidget, reason: 'button resets');

    final path = (shared!['paths']! as List).single as String;
    // Width and height sit at fixed offsets in a PNG header.
    final header = ByteData.sublistView(File(path).readAsBytesSync(), 16, 24);
    return (
      Size(header.getUint32(0).toDouble(), header.getUint32(4).toDouble()),
      shared!['text']! as String,
    );
  }

  testWidgets('shares a full-size image with the right hashtag', (tester) async {
    final (size, text) = await share(tester, teams: 16);
    expect(size.width, 1620);
    expect(text, 'Overall standings for Summer Scrims S1 #FreeFire #Esports');
  });

  testWidgets('very long tables stay within what phones can draw', (tester) async {
    final (size, _) = await share(tester, teams: 128);
    expect(size.height, lessThanOrEqualTo(8000));
  });
}
