import 'package:esports_result_maker/data/brand.dart';
import 'package:esports_result_maker/data/pro_service.dart';
import 'package:esports_result_maker/views/brand_screen.dart';
import 'package:esports_result_maker/views/home_screen.dart';
import 'package:esports_result_maker/views/pro_screen.dart';
import 'package:esports_result_maker/views/templates/board_data.dart';
import 'package:esports_result_maker/views/templates/board_template.dart';
import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'support.dart';

void main() {
  setUpAll(loadAppFonts);

  void phone(WidgetTester tester, {double textScale = 1}) {
    tester.view.physicalSize = const Size(360, 660);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  test('two designs are free and ten need Pro', () {
    expect(BoardTemplate.all.where((t) => t.isFree).map((t) => t.id), ['classic_gold', 'arcade']);
    expect(BoardTemplate.all.where((t) => !t.isFree), hasLength(10));
  });

  testWidgets('a locked design can be seen, then bought, then shared', (tester) async {
    phone(tester);
    final store = FakeStore();
    final vm = await startApp([sampleTournament()]);
    final pro = await startPro(store: store);
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen(), pro: pro));
    await tester.pumpAndSettle();
    expect(find.text('Share table'), findsOneWidget);

    await tester.tap(find.text('Podium'));
    await tester.pumpAndSettle();
    expect(find.text('Share table'), findsNothing);
    await tester.tap(find.text('Unlock with Pro'));
    await tester.pumpAndSettle();

    // Yearly is chosen to begin with; the price and renewal are spelled out.
    expect(find.text('Subscribe for ₹499.00 a year'), findsOneWidget);
    expect(find.textContaining('Renews at ₹499.00 every year'), findsOneWidget);
    // No scrolling: both plans must be in view on a small phone.
    expect(find.text('About ₹42 a month. Save 47%.'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pump();
    await tester.tap(find.text('Subscribe for ₹79.00 a month'));
    await tester.pump();
    expect(store.bought, [ProStore.monthlyId]);

    store.send(FakeStore.purchase(ProStore.monthlyId, PurchaseStatus.purchased));
    store.owned = [FakeStore.purchase(ProStore.monthlyId, PurchaseStatus.purchased)];
    await tester.pumpAndSettle();
    expect(find.textContaining('Subscribe'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Share table'), findsOneWidget);
  });

  testWidgets('a locked design is not reopened after Pro ends', (tester) async {
    phone(tester);
    final vm = await startApp([sampleTournament()]);
    vm.rememberTemplate('podium');
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Share table'), findsOneWidget);
  });

  testWidgets('says so where Pro is not sold', (tester) async {
    phone(tester, textScale: 1.3);
    final vm = await startApp([]);
    final pro = await startPro(store: FakeStore()..offers = []);
    await tester.pumpWidget(wrapApp(vm, const ProScreen(), pro: pro));
    await tester.pumpAndSettle();
    expect(find.textContaining('isn\'t available in your country'), findsOneWidget);
    expect(find.textContaining('Check your connection'), findsNothing);
    expect(find.text('Subscribe'), findsNothing);
  });

  testWidgets('says so when Play cannot be reached', (tester) async {
    phone(tester);
    final store = FakeStore()..offers = null;
    final vm = await startApp([]);
    final pro = await startPro(store: store);
    await tester.pumpWidget(wrapApp(vm, const ProScreen(), pro: pro));
    await tester.pumpAndSettle();
    expect(find.textContaining('Check your connection'), findsOneWidget);
    expect(find.textContaining('your country'), findsNothing);
    store.offers = FakeStore().offers;
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Subscribe for ₹499.00 a year'), findsOneWidget);
  });

  testWidgets('a saved brand replaces the credit, for Pro only', (tester) async {
    phone(tester);
    final vm = await startApp([sampleTournament(teams: 3)]);
    final pro = await startPro(owned: true);
    await tester.pumpWidget(wrapApp(vm, const HomeScreen(), pro: pro));
    tester.state<NavigatorState>(find.byType(Navigator)).push(
      MaterialPageRoute<void>(builder: (_) => const BrandScreen()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Owl Events');
    await tester.enterText(find.byType(TextField).last, '@owlevents');
    await tester.tap(find.text('Save brand'));
    await tester.pumpAndSettle();
    expect((vm.brand.name, vm.brand.line), ('Owl Events', '@owlevents'));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen(), pro: pro));
    await tester.pumpAndSettle();
    expect(find.text('OWL EVENTS'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    final ended = await startPro();
    await tester.pumpWidget(wrapApp(vm, const ResultTableScreen(), pro: ended));
    await tester.pumpAndSettle();
    expect(find.text('OWL EVENTS'), findsNothing);
  });

  testWidgets('every design carries the brand without overflowing', (tester) async {
    const brand = Brand(
      name: 'Wide Word Gaming Community WW',
      line: '@widewordgaming x Main Sponsor Name Here',
      logoPath: '/missing.png',
    );
    for (final template in BoardTemplate.all) {
      await tester.pumpWidget(MaterialApp(
        home: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: FittedBox(child: template.build(BoardData.sample, brand: brand)),
          ),
        ),
      ));
      expect(find.text(brand.name.toUpperCase()), findsOneWidget, reason: template.name);
      expect(find.text('MADE WITH ESPORTS RESULT MAKER'), findsNothing, reason: template.name);
      expect(tester.takeException(), isNull, reason: template.name);
    }
  });

  for (final scale in [1.0, 1.3]) {
    for (final owned in [false, true]) {
      testWidgets('Pro and brand fit a small phone at $scale, owned $owned', (tester) async {
        phone(tester, textScale: scale);
        final vm = await startApp([]);
        final pro = await startPro(owned: owned);
        for (final screen in const [ProScreen(), BrandScreen()]) {
          await tester.pumpWidget(wrapApp(vm, screen, pro: pro));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
