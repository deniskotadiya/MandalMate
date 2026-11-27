import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/language_selector_button.dart';

class OnboardingItem {
  final IconData icon;
  final String titleKey;
  final String descKey;
  final Color accentColor;

  const OnboardingItem({
    required this.icon,
    required this.titleKey,
    required this.descKey,
    required this.accentColor,
  });
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingItem> _slides = const [
    OnboardingItem(
      icon: Icons.groups_rounded,
      titleKey: 'onboarding1Title',
      descKey: 'onboarding1Desc',
      accentColor: AppTheme.primaryGreen,
    ),
    OnboardingItem(
      icon: Icons.format_list_numbered_rtl_rounded,
      titleKey: 'onboarding2Title',
      descKey: 'onboarding2Desc',
      accentColor: Color(0xFF2563EB),
    ),
    OnboardingItem(
      icon: Icons.percent_rounded,
      titleKey: 'onboarding3Title',
      descKey: 'onboarding3Desc',
      accentColor: AppTheme.accentGold,
    ),
    OnboardingItem(
      icon: Icons.event_repeat_rounded,
      titleKey: 'onboarding4Title',
      descKey: 'onboarding4Desc',
      accentColor: Color(0xFFD97706),
    ),
    OnboardingItem(
      icon: Icons.pie_chart_rounded,
      titleKey: 'onboarding5Title',
      descKey: 'onboarding5Desc',
      accentColor: Color(0xFF059669),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'has_seen_onboarding', value: 'true');
    if (mounted) {
      context.go('/auth/login');
    }
  }

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Skip and Language Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LanguageSelectorButton(isLightBackground: !isDark),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: Text(
                      lang.tr('skip'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),

            // PageView Slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemCount: _slides.length,
                itemBuilder: (context, idx) {
                  final slide = _slides[idx];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: slide.accentColor.withOpacity(0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: slide.accentColor.withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            slide.icon,
                            size: 72,
                            color: slide.accentColor,
                          ),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          lang.tr(slide.titleKey),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          lang.tr(slide.descKey),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppTheme.textLightMuted : AppTheme.textMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation & Dots
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                children: [
                  // Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (idx) {
                      final isActive = idx == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppTheme.primaryGreen
                              : (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 28),

                  ElevatedButton(
                    onPressed: _onNext,
                    child: Text(
                      _currentPage == _slides.length - 1
                          ? lang.tr('getStarted')
                          : '${lang.tr('next')}  →',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
