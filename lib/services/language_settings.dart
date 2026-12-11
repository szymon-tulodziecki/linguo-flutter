const languages = <String, String>{
  'en': 'English',
  'pl': 'Polski',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'pt': 'Português',
  'uk': 'Українська',
  'ja': '日本語',
};

String languageLabel(String code) => languages[code] ?? code.toUpperCase();

const sameLanguages = 'Choose two different languages.';

class LanguageSettings {
  static const automatic = 'auto';
  static const defaultTarget = 'pl';

  static String resolveSource(String selected, String? metadata) {
    if (selected != automatic) return selected;
    final code = metadata?.trim().toLowerCase().split(RegExp('[-_]')).first;
    const aliases = {
      'eng': 'en',
      'pol': 'pl',
      'deu': 'de',
      'ger': 'de',
      'spa': 'es',
      'fra': 'fr',
      'fre': 'fr',
      'ita': 'it',
      'por': 'pt',
      'ukr': 'uk',
      'jpn': 'ja',
    };
    final normalized = aliases[code] ?? code;
    return languages.containsKey(normalized) ? normalized! : 'en';
  }

  static bool isSource(Object? code) =>
      code == automatic || languages.containsKey(code);

  static String? refusal(String from, String to, {String? bookLanguage}) {
    if (!isSource(from) || !languages.containsKey(to)) {
      return 'Choose a supported language.';
    }
    final resolved = bookLanguage == null
        ? from
        : resolveSource(from, bookLanguage);
    if (resolved == to) return sameLanguages;
    return null;
  }
}
