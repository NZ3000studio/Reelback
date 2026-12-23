/// Selectable languages and countries used in onboarding and settings.
class NamedCode {
  const NamedCode(this.code, this.name);

  final String code;
  final String name;
}

const List<NamedCode> languageOptions = <NamedCode>[
  NamedCode('en', 'English'),
  NamedCode('es', 'Spanish'),
  NamedCode('he', 'Hebrew'),
  NamedCode('ar', 'Arabic'),
  NamedCode('fr', 'French'),
  NamedCode('de', 'German'),
  NamedCode('it', 'Italian'),
  NamedCode('pt', 'Portuguese'),
  NamedCode('ru', 'Russian'),
  NamedCode('uk', 'Ukrainian'),
  NamedCode('pl', 'Polish'),
  NamedCode('nl', 'Dutch'),
  NamedCode('sv', 'Swedish'),
  NamedCode('no', 'Norwegian'),
  NamedCode('da', 'Danish'),
  NamedCode('fi', 'Finnish'),
  NamedCode('cs', 'Czech'),
  NamedCode('hu', 'Hungarian'),
  NamedCode('ro', 'Romanian'),
  NamedCode('el', 'Greek'),
  NamedCode('tr', 'Turkish'),
  NamedCode('ja', 'Japanese'),
  NamedCode('ko', 'Korean'),
  NamedCode('zh', 'Chinese'),
  NamedCode('hi', 'Hindi'),
  NamedCode('th', 'Thai'),
  NamedCode('vi', 'Vietnamese'),
  NamedCode('id', 'Indonesian'),
  NamedCode('fa', 'Persian'),
  NamedCode('tl', 'Filipino'),
];

const List<NamedCode> countryOptions = <NamedCode>[
  NamedCode('US', 'United States'),
  NamedCode('GB', 'United Kingdom'),
  NamedCode('CA', 'Canada'),
  NamedCode('AU', 'Australia'),
  NamedCode('NZ', 'New Zealand'),
  NamedCode('IE', 'Ireland'),
  NamedCode('IL', 'Israel'),
  NamedCode('DE', 'Germany'),
  NamedCode('AT', 'Austria'),
  NamedCode('CH', 'Switzerland'),
  NamedCode('FR', 'France'),
  NamedCode('BE', 'Belgium'),
  NamedCode('NL', 'Netherlands'),
  NamedCode('ES', 'Spain'),
  NamedCode('PT', 'Portugal'),
  NamedCode('IT', 'Italy'),
  NamedCode('GR', 'Greece'),
  NamedCode('SE', 'Sweden'),
  NamedCode('NO', 'Norway'),
  NamedCode('DK', 'Denmark'),
  NamedCode('FI', 'Finland'),
  NamedCode('IS', 'Iceland'),
  NamedCode('PL', 'Poland'),
  NamedCode('CZ', 'Czechia'),
  NamedCode('SK', 'Slovakia'),
  NamedCode('HU', 'Hungary'),
  NamedCode('RO', 'Romania'),
  NamedCode('BG', 'Bulgaria'),
  NamedCode('HR', 'Croatia'),
  NamedCode('RS', 'Serbia'),
  NamedCode('SI', 'Slovenia'),
  NamedCode('UA', 'Ukraine'),
  NamedCode('RU', 'Russia'),
  NamedCode('TR', 'Turkey'),
  NamedCode('SA', 'Saudi Arabia'),
  NamedCode('AE', 'United Arab Emirates'),
  NamedCode('QA', 'Qatar'),
  NamedCode('KW', 'Kuwait'),
  NamedCode('EG', 'Egypt'),
  NamedCode('MA', 'Morocco'),
  NamedCode('ZA', 'South Africa'),
  NamedCode('NG', 'Nigeria'),
  NamedCode('KE', 'Kenya'),
  NamedCode('IN', 'India'),
  NamedCode('PK', 'Pakistan'),
  NamedCode('BD', 'Bangladesh'),
  NamedCode('LK', 'Sri Lanka'),
  NamedCode('CN', 'China'),
  NamedCode('HK', 'Hong Kong'),
  NamedCode('TW', 'Taiwan'),
  NamedCode('JP', 'Japan'),
  NamedCode('KR', 'South Korea'),
  NamedCode('TH', 'Thailand'),
  NamedCode('VN', 'Vietnam'),
  NamedCode('PH', 'Philippines'),
  NamedCode('ID', 'Indonesia'),
  NamedCode('MY', 'Malaysia'),
  NamedCode('SG', 'Singapore'),
  NamedCode('BR', 'Brazil'),
  NamedCode('MX', 'Mexico'),
  NamedCode('AR', 'Argentina'),
  NamedCode('CL', 'Chile'),
  NamedCode('CO', 'Colombia'),
  NamedCode('PE', 'Peru'),
  NamedCode('VE', 'Venezuela'),
  NamedCode('UY', 'Uruguay'),
];

final Map<String, String> _languageNames = <String, String>{
  for (final option in languageOptions) option.code: option.name,
};

final Map<String, String> _countryNames = <String, String>{
  for (final option in countryOptions) option.code: option.name,
};

String languageDisplayName(String? code) {
  if (code == null || code.isEmpty) return 'Any language';
  return _languageNames[code.toLowerCase()] ?? code.toUpperCase();
}

String countryDisplayName(String? code) {
  if (code == null || code.isEmpty) return 'United States';
  return _countryNames[code.toUpperCase()] ?? code.toUpperCase();
}
