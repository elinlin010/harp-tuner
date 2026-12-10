// Rules shared by every text that goes to both Google Play and the App Store
// (release notes, store listing). See check_release_notes.dart and
// check_store_listing.dart.

/// App locales (lib/l10n), one store text file or folder each.
const appLocales = ['en', 'de', 'fr', 'it', 'es', 'nl', 'pl', 'cs', 'sv', 'sr', 'ja', 'ko', 'zh', 'zh_TW'];

// U+266D–U+266F (♭ ♮ ♯) and the pictographic ranges App Store Connect rejects.
final forbiddenInStoreText = RegExp(
  r'[♭-♯]'
  r'|[☀-➿]'
  r'|[⬀-⯿]'
  r'|️'
  r'|[\u{1F000}-\u{1FAFF}]',
  unicode: true,
);

/// One problem per forbidden character in [text], prefixed with [where].
List<String> forbiddenCharacterProblems(String where, String text) => [
      for (final match in forbiddenInStoreText.allMatches(text))
        '$where: "${match.group(0)}" '
            '(U+${match.group(0)!.runes.first.toRadixString(16).toUpperCase().padLeft(4, '0')}) '
            'is not allowed in store text',
    ];
