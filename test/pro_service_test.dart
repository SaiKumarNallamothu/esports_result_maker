import 'dart:async';

import 'package:esports_result_maker/data/ad_service.dart';
import 'package:esports_result_maker/data/pro_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeStore store;
  setUp(() async {
    await startApp([]);
    store = FakeStore();
  });

  Future<ProService> startBuying() async {
    final pro = await startPro(store: store);
    await pro.loadPlans();
    pro.buy(pro.yearly!);
    await pumpEventQueue();
    expect(pro.buying, isTrue);
    return pro;
  }

  test('a paid purchase unlocks Pro, turns ads off and is confirmed', () async {
    final pro = await startBuying();
    expect(AdService.adFree.value, isFalse);
    store.send(FakeStore.purchase(ProStore.yearlyId, PurchaseStatus.purchased, unconfirmed: true));
    await pumpEventQueue();
    expect((pro.isPro, pro.buying, AdService.adFree.value), (true, false, true));
    expect(store.completed, [ProStore.yearlyId]);
  });

  test('pending, failed, cancelled and unknown purchases unlock nothing', () async {
    for (final (id, status, says) in [
      (ProStore.yearlyId, PurchaseStatus.pending, contains('pending')),
      (ProStore.yearlyId, PurchaseStatus.error, contains('didn\'t go through')),
      (ProStore.yearlyId, PurchaseStatus.canceled, isNull),
      ('something_else', PurchaseStatus.purchased, isNull),
    ]) {
      final pro = await startBuying();
      store.send(FakeStore.purchase(id, status, unconfirmed: true));
      await pumpEventQueue();
      expect((pro.isPro, pro.buying), (false, false), reason: '$id $status');
      expect(pro.message, says);
      expect(store.completed, isEmpty);
    }
  });

  test('the button recovers when the sheet fails to open or says nothing', () async {
    final pro = await startBuying();
    pro.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(pro.buying, isFalse);

    store.opens = false;
    await pro.buy(pro.monthly!);
    expect(pro.buying, isFalse);
    expect(pro.message, contains('Couldn\'t open Google Play'));
  });

  test('Pro survives being offline and ends when the subscription does', () async {
    await startPro(store: store, owned: true);
    store.owned = null;
    final offline = await startPro(store: store);
    expect(offline.isPro, isTrue);

    store.owned = [];
    offline.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect((offline.isPro, AdService.adFree.value), (false, false));
    expect((await startPro(store: store)).isPro, isFalse);
  });

  test('restore finds a subscription or says why not', () async {
    final pro = await startPro(store: store);
    await pro.restore();
    expect(pro.message, contains('No active subscription'));
    store.owned = null;
    await pro.restore();
    expect(pro.message, contains('Couldn\'t reach'));
    store.owned = [FakeStore.purchase(ProStore.monthlyId, PurchaseStatus.purchased, unconfirmed: true)];
    await pro.restore();
    expect((pro.isPro, pro.message), (true, null));
    expect(store.completed, [ProStore.monthlyId]);
  });

  testWidgets('Pro ends within a minute, even if the app is never left', (tester) async {
    final pro = await startPro(store: store, owned: true);
    pro.keepChecking();
    await tester.pump(const Duration(minutes: 3));
    expect(pro.isPro, isTrue);
    store.owned = [];
    await tester.pump(const Duration(minutes: 1));
    expect((pro.isPro, AdService.adFree.value), (false, false));

    // Nothing is asked in the background.
    pro.didChangeAppLifecycleState(AppLifecycleState.paused);
    store.owned = [FakeStore.purchase(ProStore.monthlyId, PurchaseStatus.purchased)];
    await tester.pump(const Duration(minutes: 5));
    expect(pro.isPro, isFalse);
    pro.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(pro.isPro, isTrue);
    pro.stopChecking();
  });

  test('a late answer does not undo a purchase that just went through', () async {
    final pro = await startBuying();
    final slow = Completer<void>();
    store.hold = slow.future;
    final asked = pro.refresh();
    store.send(FakeStore.purchase(ProStore.yearlyId, PurchaseStatus.purchased));
    await pumpEventQueue();
    slow.complete();
    await asked;
    expect(pro.isPro, isTrue);
  });
}
