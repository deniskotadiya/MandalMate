import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'core/ads/ad_helper.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    debugPrint('Firebase successfully initialized!');
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }

  try {
    await MobileAds.instance.initialize();
    AdHelper.loadInterstitialAd();
    debugPrint('Google Mobile Ads successfully initialized!');
  } catch (e) {
    debugPrint('MobileAds initialization warning: $e');
  }

  runApp(const ProviderScope(child: MandalMateApp()));
}
