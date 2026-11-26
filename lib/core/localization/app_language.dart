import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage {
  english(code: 'en', label: 'English', nativeName: 'English', flag: '🇬🇧'),
  gujarati(code: 'gu', label: 'Gujarati', nativeName: 'ગુજરાતી', flag: '🇮🇳'),
  hindi(code: 'hi', label: 'Hindi', nativeName: 'हिन्दी', flag: '🇮🇳');

  final String code;
  final String label;
  final String nativeName;
  final String flag;

  const AppLanguage({
    required this.code,
    required this.label,
    required this.nativeName,
    required this.flag,
  });
}

class LanguageNotifier extends StateNotifier<AppLanguage> {
  LanguageNotifier() : super(AppLanguage.gujarati); // Default to Gujarati for Mandal community

  void setLanguage(AppLanguage language) {
    state = language;
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, AppLanguage>((ref) {
  return LanguageNotifier();
});
