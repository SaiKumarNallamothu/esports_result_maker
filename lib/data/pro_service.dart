import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'ad_service.dart';
import 'hive_service.dart';

/// A way to pay for Pro, priced by Google Play in the buyer's own currency.
class ProPlan {
  final String id;
  final String price;
  final double rawPrice;
  final String currencySymbol;
  final ProductDetails? details;

  const ProPlan({
    required this.id,
    required this.price,
    required this.rawPrice,
    required this.currencySymbol,
    this.details,
  });
}

/// What the app needs from a store. Tests use a fake one.
abstract class ProStore {
  /// Must match the subscription IDs in Play Console.
  static const monthlyId = 'pro_monthly';
  static const yearlyId = 'pro_yearly';
  static const ids = {monthlyId, yearlyId};

  Stream<List<PurchaseDetails>> get updates;

  /// Plans on sale to this buyer: empty if there are none in their country,
  /// null if the store can't be reached.
  Future<List<ProPlan>?> plans();

  /// Opens the payment sheet. False if it couldn't be opened.
  Future<bool> buy(ProPlan plan);
  Future<void> complete(PurchaseDetails purchase);

  /// Subscriptions running right now, or null if the store can't be reached.
  Future<List<PurchaseDetails>?> active();
}

class PlayStore implements ProStore {
  InAppPurchase get _store => InAppPurchase.instance;

  @override
  Stream<List<PurchaseDetails>> get updates => _store.purchaseStream;

  @override
  Future<List<ProPlan>?> plans() async {
    if (!Platform.isAndroid || !await _store.isAvailable()) return null;
    final response = await _store.queryProductDetails(ProStore.ids);
    if (response.error != null) return null;
    final plans = <String, ProPlan>{};
    for (final product in response.productDetails) {
      // Play lists every offer separately. Show the ordinary price, not the
      // first phase of a trial.
      if (product is GooglePlayProductDetails) {
        final index = product.subscriptionIndex;
        final offers = product.productDetails.subscriptionOfferDetails;
        if (index != null && offers?[index].offerId != null) continue;
      }
      plans[product.id] = ProPlan(
        id: product.id,
        price: product.price,
        rawPrice: product.rawPrice,
        currencySymbol: product.currencySymbol,
        details: product,
      );
    }
    if (plans.isEmpty && !await _answers()) return null;
    return plans.values.toList();
  }

  /// The plugin hides Play's network errors, so no plans can mean either "not
  /// sold here" or "offline". True only if Play is really there to ask.
  Future<bool> _answers() async {
    const limit = Duration(seconds: 5);
    try {
      await InternetAddress.lookup('play.google.com').timeout(limit);
      return (await _store.countryCode().timeout(limit)).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> buy(ProPlan plan) => _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: plan.details!),
      );

  @override
  Future<void> complete(PurchaseDetails purchase) =>
      _store.completePurchase(purchase);

  @override
  Future<List<PurchaseDetails>?> active() async {
    if (!Platform.isAndroid || !await _store.isAvailable()) return null;
    final response = await _store
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases();
    return response.error == null ? response.pastPurchases : null;
  }
}

/// Knows whether this user has Pro, and sells it to them if not.
///
/// Google Play is the source of truth: it is asked at launch, on every return
/// to the app, and every minute in between. The last answer is stored, so Pro also works offline.
class ProService extends ChangeNotifier with WidgetsBindingObserver {
  final ProStore _store;
  final HiveService _hive = HiveService();
  StreamSubscription<List<PurchaseDetails>>? _updates;
  Timer? _checks;
  bool _inForeground = true;

  /// Purchases accepted so far, to spot one that lands during a refresh.
  int _accepted = 0;

  ProService([ProStore? store]) : _store = store ?? PlayStore() {
    _isPro = _hive.isPro;
    AdService.setAdFree(_isPro);
  }

  late bool _isPro;
  bool get isPro => _isPro;

  List<ProPlan> _plans = [];

  /// The store answered, and sells no plan in this buyer's country.
  bool _notSoldHere = false;
  bool get notSoldHere => _notSoldHere;

  ProPlan? get monthly => _plan(ProStore.monthlyId);
  ProPlan? get yearly => _plan(ProStore.yearlyId);
  ProPlan? _plan(String id) {
    for (final plan in _plans) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  bool _loadingPlans = false;
  bool get loadingPlans => _loadingPlans;

  bool _buying = false;
  bool get buying => _buying;

  /// Completes when the open payment sheet is done with.
  Completer<void>? _sheetClosed;

  /// Something the buyer should know, such as a payment still clearing.
  String? _message;
  String? get message => _message;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    _updates = _store.updates.listen(_onUpdates, onError: (_) => _failed());
    await refresh();
  }

  /// Notices a subscription that ends while the app stays open. Play sends no
  /// word of that, and answers from the phone, so asking often is cheap.
  void keepChecking() {
    _checks ??= Timer.periodic(const Duration(minutes: 1), (_) {
      if (_inForeground && !_buying) refresh();
    });
  }

  void stopChecking() => _checks?.cancel();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stopChecking();
    _updates?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (!_inForeground) return;
    // Back from the payment sheet, with or without an answer.
    if (_buying) {
      _finishBuying();
      notifyListeners();
    }
    refresh();
  }

  /// Asks the store what is active. Returns false if it couldn't be reached.
  Future<bool> refresh() async {
    final accepted = _accepted;
    try {
      final active = await _store.active();
      if (active == null) return false;
      var owned = false;
      for (final purchase in active) {
        owned = await _accept(purchase) || owned;
      }
      // An answer older than a purchase that just went through is no reason to
      // take Pro away again.
      if (owned || accepted == _accepted) _setPro(owned);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> loadPlans() async {
    if (_loadingPlans) return;
    _loadingPlans = true;
    _message = null;
    notifyListeners();
    try {
      final plans = await _store.plans();
      _plans = plans ?? [];
      _notSoldHere = plans != null && plans.isEmpty;
    } catch (_) {
      _plans = [];
      _notSoldHere = false;
    }
    _loadingPlans = false;
    notifyListeners();
  }

  Future<void> buy(ProPlan plan) async {
    _buying = true;
    _message = null;
    notifyListeners();
    try {
      final closed = _sheetClosed = Completer<void>();
      // Paying can mean minutes in a UPI app. That is no reason for an ad.
      await AdService.duringExternalFlow(() async {
        if (await _store.buy(plan)) {
          await closed.future;
        } else {
          _failed();
        }
      });
    } catch (_) {
      _failed();
    }
  }

  Future<void> restore() async {
    _message = null;
    final reached = await refresh();
    if (!_isPro) {
      _message = reached
          ? 'No active subscription on this Google account.'
          : 'Couldn\'t reach Google Play. Check your connection and try again.';
    }
    notifyListeners();
  }

  Future<void> _onUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          if (await _accept(purchase)) {
            _accepted++;
            _setPro(true);
          }
        case PurchaseStatus.pending:
          _message = 'Payment is pending. Pro turns on as soon as it clears.';
        case PurchaseStatus.canceled:
          _message = null;
        case PurchaseStatus.error:
          _message = 'The payment didn\'t go through. You haven\'t been charged.';
      }
    }
    _finishBuying();
    notifyListeners();
  }

  void _finishBuying() {
    _buying = false;
    if (_sheetClosed?.isCompleted == false) _sheetClosed!.complete();
  }

  /// True for a paid Pro purchase. Confirms it with the store, which refunds
  /// anything left unconfirmed for three days.
  Future<bool> _accept(PurchaseDetails purchase) async {
    final paid = purchase.status == PurchaseStatus.purchased ||
        purchase.status == PurchaseStatus.restored;
    if (!paid || !ProStore.ids.contains(purchase.productID)) return false;
    if (purchase.pendingCompletePurchase) {
      try {
        await _store.complete(purchase);
      } catch (_) {
        // Tried again on the next refresh.
      }
    }
    return true;
  }

  void _failed() {
    _finishBuying();
    _message = 'Couldn\'t open Google Play. Try again in a moment.';
    notifyListeners();
  }

  void _setPro(bool value) {
    if (value) _message = null;
    if (value == _isPro) return;
    _isPro = value;
    _hive.saveIsPro(value);
    AdService.setAdFree(value);
    notifyListeners();
  }
}
