class CountryCode {
  final String name;
  final String code;
  final String flag;
  final int minLength;
  final int maxLength;

  const CountryCode({
    required this.name,
    required this.code,
    required this.flag,
    this.minLength = 10,
    this.maxLength = 10,
  });

  String get display => '$flag $code';
}

const List<CountryCode> kSupportedCountries = [
  CountryCode(name: 'India', code: '+91', flag: '🇮🇳', minLength: 10, maxLength: 10),
  CountryCode(name: 'United States', code: '+1', flag: '🇺🇸', minLength: 10, maxLength: 10),
  CountryCode(name: 'United Kingdom', code: '+44', flag: '🇬🇧', minLength: 10, maxLength: 11),
  CountryCode(name: 'United Arab Emirates', code: '+971', flag: '🇦🇪', minLength: 9, maxLength: 9),
  CountryCode(name: 'Canada', code: '+1', flag: '🇨🇦', minLength: 10, maxLength: 10),
  CountryCode(name: 'Australia', code: '+61', flag: '🇦🇺', minLength: 9, maxLength: 9),
  CountryCode(name: 'Singapore', code: '+65', flag: '🇸🇬', minLength: 8, maxLength: 8),
  CountryCode(name: 'Kenya', code: '+254', flag: '🇰🇪', minLength: 9, maxLength: 9),
  CountryCode(name: 'Tanzania', code: '+255', flag: '🇹🇿', minLength: 9, maxLength: 9),
  CountryCode(name: 'Uganda', code: '+256', flag: '🇺🇬', minLength: 9, maxLength: 9),
  CountryCode(name: 'New Zealand', code: '+64', flag: '🇳🇿', minLength: 8, maxLength: 10),
  CountryCode(name: 'Germany', code: '+49', flag: '🇩🇪', minLength: 10, maxLength: 11),
];
