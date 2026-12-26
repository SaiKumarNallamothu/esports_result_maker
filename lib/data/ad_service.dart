import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Loads and shows ads so that nearly every ad requested is also shown.
///
/// * Interstitials load when a flow that ends in one starts (creating a
///   tournament, opening results), never at launch, and share one cooldown.
/// * App open ads load only in the foreground and show only when someone
///   returns after a real absence, not after the gallery or the share sheet.
/// * Outside release builds every unit is Google's sample unit, so testing
///   never counts as invalid traffic.
class AdService with WidgetsBindingObserver {
  AdService._();
  static final AdService _instance = AdService._();

  /// Turned off by tests, which have no ads plugin.
  @visibleForTesting
  static bool enabled = true;

  static String get bannerAdUnitId => _unit(
        live: 'ca-app-pub-9215767386390942/8262716510',
        androidTest: 'ca-app-pub-3940256099942544/6300978111',
        iosTest: 'ca-app-pub-3940256099942544/2934735716',
      );

  static String get _interstitialAdUnitId => _unit(
        live: 'ca-app-pub-9215767386390942/3936458693',
        androidTest: 'ca-app-pub-3940256099942544/1033173712',
        iosTest: 'ca-app-pub-3940256099942544/4411468910',
      );

  static String get _appOpenAdUnitId => _unit(
        live: 'ca-app-pub-9215767386390942/8614070306',
        androidTest: 'ca-app-pub-3940256099942544/9257395921',
        iosTest: 'ca-app-pub-3940256099942544/5575463023',
      );

  static String _unit({
    required String live,
    required String androidTest,
    required String iosTest,
  }) {
    if (kReleaseMode) return live;
    return Platform.isIOS ? iosTest : androidTest;
  }

  /// Minimum gap between two full-screen ads of any kind.
  static const _cooldown = Duration(seconds: 75);

  /// A new interstitial may be requested this long after the last ad.
  static const _reloadAfter = Duration(seconds: 60);
  static const _interstitialLifetime = Duration(minutes: 55);
  static const _appOpenLifetime = Duration(hours: 4);

  /// Shorter trips away, such as checking a chat for a team name, are ignored.
  static const _minimumAbsence = Duration(seconds: 30);

  /// True while the user has Pro. Nothing loads or shows.
  static final ValueNotifier<bool> adFree = ValueNotifier(false);

  bool _started = false;
  bool _ready = false;
  bool _isShowingAd = false;
  DateTime? _lastFullScreenAd;

  InterstitialAd? _interstitial;
  DateTime? _interstitialLoadedAt;
  bool _interstitialLoading = false;

  AppOpenAd? _appOpen;
  DateTime? _appOpenLoadedAt;
  bool _appOpenLoading = false;

  DateTime? _leftAt;
  int _externalFlows = 0;
  bool _adClickPending = false;

  static Future<void> init() async {
    if (!enabled || adFree.value || _instance._started) return;
    _instance._started = true;
    await MobileAds.instance.initialize();
    _instance._ready = true;
    WidgetsBinding.instance.addObserver(_instance);
    _instance._loadAppOpen();
  }

  static void setAdFree(bool value) {
    final ended = adFree.value && !value;
    adFree.value = value;
    if (ended) init();
    if (!value) return;
    _instance._interstitial?.dispose();
    _instance._interstitial = null;
    _instance._appOpen?.dispose();
    _instance._appOpen = null;
  }

  /// Wraps anything that sends the user to another app and straight back
  /// (gallery, share sheet) so the return does not trigger an app open ad.
  static Future<T> duringExternalFlow<T>(Future<T> Function() action) async {
    _instance._externalFlows++;
    try {
      return await action();
    } finally {
      _instance._externalFlows--;
    }
  }

  static bool _olderThan(DateTime? time, Duration age) =>
      time == null || DateTime.now().difference(time) >= age;

  // --- Interstitial ---

  /// Call when the user enters a flow that ends in [showInterstitial].
  static void preloadInterstitial() => _instance._loadInterstitial();

  void _loadInterstitial() {
    if (!_ready || adFree.value || _interstitialLoading) return;
    if (_interstitial != null) {
      if (!_olderThan(_interstitialLoadedAt, _interstitialLifetime)) return;
      _interstitial!.dispose();
      _interstitial = null;
    }
    if (!_olderThan(_lastFullScreenAd, _reloadAfter)) return;

    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _interstitialLoadedAt = DateTime.now();
          _interstitialLoading = false;
        },
        onAdFailedToLoad: (_) => _interstitialLoading = false,
      ),
    );
  }

  /// Shows an interstitial if one is ready and the cooldown has passed, then
  /// calls [onDone]. Calls [onDone] immediately otherwise.
  static void showInterstitial(VoidCallback onDone) =>
      _instance._showInterstitial(onDone);

  void _showInterstitial(VoidCallback onDone) {
    final ad = _interstitial;
    if (ad == null ||
        adFree.value ||
        _isShowingAd ||
        !_olderThan(_lastFullScreenAd, _cooldown) ||
        _olderThan(_interstitialLoadedAt, _interstitialLifetime)) {
      onDone();
      return;
    }

    _interstitial = null;
    _isShowingAd = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _finishFullScreen(shown: true);
        ad.dispose();
        onDone();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        _finishFullScreen(shown: false);
        ad.dispose();
        onDone();
      },
    );
    ad.show();
  }

  void _finishFullScreen({required bool shown}) {
    _isShowingAd = false;
    if (shown) _lastFullScreenAd = DateTime.now();
  }

  // --- App open ---

  void _loadAppOpen() {
    if (!_ready || adFree.value || _appOpenLoading) return;
    if (_appOpen != null) {
      if (!_olderThan(_appOpenLoadedAt, _appOpenLifetime)) return;
      _appOpen!.dispose();
      _appOpen = null;
    }

    _appOpenLoading = true;
    AppOpenAd.load(
      adUnitId: _appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpen = ad;
          _appOpenLoadedAt = DateTime.now();
          _appOpenLoading = false;
        },
        onAdFailedToLoad: (_) => _appOpenLoading = false,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final expected = _isShowingAd || _externalFlows > 0 || _adClickPending;
      _adClickPending = false;
      _leftAt = expected ? null : DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final leftAt = _leftAt;
      _leftAt = null;
      if (leftAt != null && _olderThan(leftAt, _minimumAbsence)) {
        _showAppOpen();
      }
    }
  }

  void _showAppOpen() {
    if (adFree.value) return;
    final ad = _appOpen;
    if (ad == null || _olderThan(_appOpenLoadedAt, _appOpenLifetime)) {
      _loadAppOpen();
      return;
    }
    if (_isShowingAd || !_olderThan(_lastFullScreenAd, _cooldown)) return;

    _appOpen = null;
    _isShowingAd = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _finishFullScreen(shown: true);
        ad.dispose();
        _loadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        _finishFullScreen(shown: false);
        ad.dispose();
      },
    );
    ad.show();
  }
}

/// Bottom banner. Its space is reserved from the first frame, so the buttons
/// above it never jump under a finger when the ad arrives.
class BannerAdSlot extends StatefulWidget {
  const BannerAdSlot({super.key});

  @override
  State<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<BannerAdSlot> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _failed = !AdService.enabled || AdService.adFree.value;

  @override
  void initState() {
    super.initState();
    if (_failed) return;
    AdService.adFree.addListener(_onAdFree);
    _ad = BannerAd(
      adUnitId: AdService.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
          if (mounted) setState(() => _failed = true);
        },
        onAdClicked: (_) => AdService._instance._adClickPending = true,
      ),
    )..load();
  }

  void _onAdFree() {
    if (AdService.adFree.value) setState(() => _failed = true);
  }

  @override
  void dispose() {
    AdService.adFree.removeListener(_onAdFree);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          height: AdSize.banner.height.toDouble(),
          child: _loaded
              ? Center(
                  child: SizedBox(
                    width: AdSize.banner.width.toDouble(),
                    child: AdWidget(ad: _ad!),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
