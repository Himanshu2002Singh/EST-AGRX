/// Language option linked to a country (per meeting: show only local
/// languages for the selected country, with English always available).
class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;
}

const LanguageOption englishLanguage = LanguageOption(
  code: 'en',
  name: 'English',
);

/// Global country metadata for multi-country onboarding, phone OTP, and
/// country-driven language selection.
class CountryOption {
  const CountryOption({
    required this.name,
    required this.isoCode,
    required this.dialCode,
    required this.flag,
    required this.languages,
  });

  final String name;
  final String isoCode;
  final String dialCode;
  final String flag;
  final List<LanguageOption> languages;
}

/// Curated global list of countries with commonly spoken languages.
/// English is always kept as a common option everywhere.
const List<CountryOption> globalCountries = [
  CountryOption(
    name: 'Australia',
    isoCode: 'AU',
    dialCode: '+61',
    flag: '🇦🇺',
    languages: [englishLanguage],
  ),
  CountryOption(
    name: 'Bangladesh',
    isoCode: 'BD',
    dialCode: '+880',
    flag: '🇧🇩',
    languages: [
      englishLanguage,
      LanguageOption(code: 'bn', name: 'Bengali'),
    ],
  ),
  CountryOption(
    name: 'Brazil',
    isoCode: 'BR',
    dialCode: '+55',
    flag: '🇧🇷',
    languages: [
      englishLanguage,
      LanguageOption(code: 'pt', name: 'Portuguese'),
    ],
  ),
  CountryOption(
    name: 'Canada',
    isoCode: 'CA',
    dialCode: '+1',
    flag: '🇨🇦',
    languages: [
      englishLanguage,
      LanguageOption(code: 'fr', name: 'French'),
    ],
  ),
  CountryOption(
    name: 'Egypt',
    isoCode: 'EG',
    dialCode: '+20',
    flag: '🇪🇬',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ar', name: 'Arabic'),
    ],
  ),
  CountryOption(
    name: 'Ethiopia',
    isoCode: 'ET',
    dialCode: '+251',
    flag: '🇪🇹',
    languages: [
      englishLanguage,
      LanguageOption(code: 'am', name: 'Amharic'),
      LanguageOption(code: 'om', name: 'Oromo'),
    ],
  ),
  CountryOption(
    name: 'France',
    isoCode: 'FR',
    dialCode: '+33',
    flag: '🇫🇷',
    languages: [
      englishLanguage,
      LanguageOption(code: 'fr', name: 'French'),
    ],
  ),
  CountryOption(
    name: 'Germany',
    isoCode: 'DE',
    dialCode: '+49',
    flag: '🇩🇪',
    languages: [
      englishLanguage,
      LanguageOption(code: 'de', name: 'German'),
    ],
  ),
  CountryOption(
    name: 'Ghana',
    isoCode: 'GH',
    dialCode: '+233',
    flag: '🇬🇭',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ak', name: 'Akan / Twi'),
      LanguageOption(code: 'ee', name: 'Ewe'),
    ],
  ),
  CountryOption(
    name: 'India',
    isoCode: 'IN',
    dialCode: '+91',
    flag: '🇮🇳',
    languages: [
      englishLanguage,
      LanguageOption(code: 'hi', name: 'Hindi'),
      LanguageOption(code: 'mr', name: 'Marathi'),
      LanguageOption(code: 'pa', name: 'Punjabi'),
      LanguageOption(code: 'ta', name: 'Tamil'),
      LanguageOption(code: 'te', name: 'Telugu'),
      LanguageOption(code: 'gu', name: 'Gujarati'),
      LanguageOption(code: 'bn', name: 'Bengali'),
    ],
  ),
  CountryOption(
    name: 'Indonesia',
    isoCode: 'ID',
    dialCode: '+62',
    flag: '🇮🇩',
    languages: [
      englishLanguage,
      LanguageOption(code: 'id', name: 'Indonesian'),
    ],
  ),
  CountryOption(
    name: 'Kenya',
    isoCode: 'KE',
    dialCode: '+254',
    flag: '🇰🇪',
    languages: [
      englishLanguage,
      LanguageOption(code: 'sw', name: 'Swahili'),
    ],
  ),
  CountryOption(
    name: 'Malaysia',
    isoCode: 'MY',
    dialCode: '+60',
    flag: '🇲🇾',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ms', name: 'Malay'),
      LanguageOption(code: 'zh', name: 'Chinese'),
      LanguageOption(code: 'ta', name: 'Tamil'),
    ],
  ),
  CountryOption(
    name: 'Mexico',
    isoCode: 'MX',
    dialCode: '+52',
    flag: '🇲🇽',
    languages: [
      englishLanguage,
      LanguageOption(code: 'es', name: 'Spanish'),
    ],
  ),
  CountryOption(
    name: 'Netherlands',
    isoCode: 'NL',
    dialCode: '+31',
    flag: '🇳🇱',
    languages: [
      englishLanguage,
      LanguageOption(code: 'nl', name: 'Dutch'),
    ],
  ),
  CountryOption(
    name: 'Nigeria',
    isoCode: 'NG',
    dialCode: '+234',
    flag: '🇳🇬',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ha', name: 'Hausa'),
      LanguageOption(code: 'yo', name: 'Yoruba'),
      LanguageOption(code: 'ig', name: 'Igbo'),
    ],
  ),
  CountryOption(
    name: 'Pakistan',
    isoCode: 'PK',
    dialCode: '+92',
    flag: '🇵🇰',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ur', name: 'Urdu'),
      LanguageOption(code: 'pa', name: 'Punjabi'),
    ],
  ),
  CountryOption(
    name: 'Philippines',
    isoCode: 'PH',
    dialCode: '+63',
    flag: '🇵🇭',
    languages: [
      englishLanguage,
      LanguageOption(code: 'tl', name: 'Filipino / Tagalog'),
    ],
  ),
  CountryOption(
    name: 'South Africa',
    isoCode: 'ZA',
    dialCode: '+27',
    flag: '🇿🇦',
    languages: [
      englishLanguage,
      LanguageOption(code: 'af', name: 'Afrikaans'),
      LanguageOption(code: 'zu', name: 'Zulu'),
      LanguageOption(code: 'xh', name: 'Xhosa'),
    ],
  ),
  CountryOption(
    name: 'Spain',
    isoCode: 'ES',
    dialCode: '+34',
    flag: '🇪🇸',
    languages: [
      englishLanguage,
      LanguageOption(code: 'es', name: 'Spanish'),
    ],
  ),
  CountryOption(
    name: 'Tanzania',
    isoCode: 'TZ',
    dialCode: '+255',
    flag: '🇹🇿',
    languages: [
      englishLanguage,
      LanguageOption(code: 'sw', name: 'Swahili'),
    ],
  ),
  CountryOption(
    name: 'Thailand',
    isoCode: 'TH',
    dialCode: '+66',
    flag: '🇹🇭',
    languages: [
      englishLanguage,
      LanguageOption(code: 'th', name: 'Thai'),
    ],
  ),
  CountryOption(
    name: 'Uganda',
    isoCode: 'UG',
    dialCode: '+256',
    flag: '🇺🇬',
    languages: [
      englishLanguage,
      LanguageOption(code: 'sw', name: 'Swahili'),
      LanguageOption(code: 'lg', name: 'Luganda'),
    ],
  ),
  CountryOption(
    name: 'United Arab Emirates',
    isoCode: 'AE',
    dialCode: '+971',
    flag: '🇦🇪',
    languages: [
      englishLanguage,
      LanguageOption(code: 'ar', name: 'Arabic'),
    ],
  ),
  CountryOption(
    name: 'United Kingdom',
    isoCode: 'GB',
    dialCode: '+44',
    flag: '🇬🇧',
    languages: [englishLanguage],
  ),
  CountryOption(
    name: 'United States',
    isoCode: 'US',
    dialCode: '+1',
    flag: '🇺🇸',
    languages: [
      englishLanguage,
      LanguageOption(code: 'es', name: 'Spanish'),
    ],
  ),
  CountryOption(
    name: 'Vietnam',
    isoCode: 'VN',
    dialCode: '+84',
    flag: '🇻🇳',
    languages: [
      englishLanguage,
      LanguageOption(code: 'vi', name: 'Vietnamese'),
    ],
  ),
];

CountryOption? findCountryByIso(String isoCode) {
  final upper = isoCode.trim().toUpperCase();
  for (final country in globalCountries) {
    if (country.isoCode == upper) return country;
  }
  return null;
}

CountryOption? findCountryByDialCode(String dialCode) {
  final trimmed = dialCode.trim();
  for (final country in globalCountries) {
    if (country.dialCode == trimmed) return country;
  }
  return null;
}
