import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdHelper {
  // =========================================================================
  // MASTER ADS CONTROL FLAG
  // =========================================================================
  /// Set this to `false` to completely STOP / DISABLE ALL ADS throughout the app
  /// for your personal use or ad-free experience.
  static bool enableAds = true;

  /// In debug mode, Google AdMob strictly bans accounts for clicking or viewing
  /// live ads from own devices. When true, loads Google's official sample IDs
  /// during debug, and automatically switches to your live IDs in release!
  static bool useTestAdsInDebug = true;

  // =========================================================================
  // LIVE AD UNIT IDS
  // =========================================================================
  static const String _liveAndroidBanner = 'ca-app-pub-1596973530187567/5700684005';
  static const String _liveAndroidInterstitial = 'ca-app-pub-1596973530187567/4123878459';

  static const String _liveIosBanner = 'ca-app-pub-1596973530187567/6558470105';
  static const String _liveIosInterstitial = 'ca-app-pub-1596973530187567/4419071121';

  // Google Official Test IDs
  static const String _testAndroidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testAndroidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testIosInterstitial = 'ca-app-pub-3940256099942544/4411468910';

  static String get bannerAdUnitId {
    final useTest = kDebugMode && useTestAdsInDebug;
    if (Platform.isAndroid) {
      return useTest ? _testAndroidBanner : _liveAndroidBanner;
    } else if (Platform.isIOS) {
      return useTest ? _testIosBanner : _liveIosBanner;
    }
    return '';
  }

  static String get interstitialAdUnitId {
    final useTest = kDebugMode && useTestAdsInDebug;
    if (Platform.isAndroid) {
      return useTest ? _testAndroidInterstitial : _liveAndroidInterstitial;
    } else if (Platform.isIOS) {
      return useTest ? _testIosInterstitial : _liveIosInterstitial;
    }
    return '';
  }

  // =========================================================================
  // INTERSTITIAL AD MANAGER
  // =========================================================================
  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialLoading = false;

  static void loadInterstitialAd() {
    if (!enableAds) return;
    if (_interstitialAd != null || _isInterstitialLoading) return;

    final adUnitId = interstitialAdUnitId;
    if (adUnitId.isEmpty) return;

    _isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitialAd = null;
              loadInterstitialAd(); // Preload next
            },
            onAdFailedToShowFullScreenContent: (ad, err) {
              ad.dispose();
              _interstitialAd = null;
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (err) {
          debugPrint('InterstitialAd failed to load: $err');
          _isInterstitialLoading = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  static void showInterstitialAd({VoidCallback? onDismissed}) {
    if (!enableAds) {
      onDismissed?.call();
      return;
    }

    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitialAd();
          onDismissed?.call();
        },
        onAdFailedToShowFullScreenContent: (ad, err) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitialAd();
          onDismissed?.call();
        },
      );
      _interstitialAd!.show();
    } else {
      loadInterstitialAd();
      onDismissed?.call();
    }
  }
}

// =============================================================================
// REUSABLE BANNER AD WIDGET
// =============================================================================
class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  void _loadBanner() {
    if (!AdHelper.enableAds) return;

    final adUnitId = AdHelper.bannerAdUnitId;
    if (adUnitId.isEmpty) return;

    _bannerAd = BannerAd(
      adUnitId: adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: $error');
          ad.dispose();
          if (mounted) setState(() => _isLoaded = false);
        },
      ),
    );

    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdHelper.enableAds || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
