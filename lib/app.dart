import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';

class MandalMateApp extends ConsumerStatefulWidget {
  const MandalMateApp({super.key});

  @override
  ConsumerState<MandalMateApp> createState() => _MandalMateAppState();
}

class _MandalMateAppState extends ConsumerState<MandalMateApp> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    _appLinks = AppLinks();
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleLink(uri);
    }).catchError((e) {
      debugPrint('Error getting initial deep link: $e');
    });

    _linkSub = _appLinks.uriLinkStream.listen((uri) {
      _handleLink(uri);
    }, onError: (e) {
      debugPrint('Error listening to deep links: $e');
    });
  }

  void _handleLink(Uri uri) {
    debugPrint('Received Deep Link: $uri');
    String? code;
    if (uri.path == '/join' || uri.host == 'join' || uri.pathSegments.contains('join')) {
      code = uri.queryParameters['code'];
    }
    if (code != null && code.isNotEmpty) {
      appRouter.push('/join-mandal?code=$code');
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'MandalMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
