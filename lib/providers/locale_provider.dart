import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';

const _kLocaleKey = 'app_locale';

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<Locale> {
  SharedPreferences? _prefs;

  @override
  Locale build() {
    _load();
    return const Locale('en');
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final stored = _prefs!.getString(_kLocaleKey);
      if (stored == null) return;
      final locale = _parse(stored);
      // A language the app no longer offers (Russian, removed after 1.5.3)
      // stays English rather than showing a language the picker can't select.
      if (!AppLocalizations.delegate.isSupported(locale)) return;
      state = locale;
    } catch (e) {
      debugPrint('LocaleNotifier: failed to load saved locale: $e');
    }
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setString(_kLocaleKey, _key(locale));
    } catch (e) {
      debugPrint('LocaleNotifier: failed to save locale: $e');
    }
  }

  /// 'en', 'zh_TW', or with a script 'sr_Latn' (four letters = script).
  static String _key(Locale l) => [
    l.languageCode,
    if (l.scriptCode?.isNotEmpty ?? false) l.scriptCode!,
    if (l.countryCode?.isNotEmpty ?? false) l.countryCode!,
  ].join('_');

  static Locale _parse(String stored) {
    final parts = stored.split('_');
    String? script, country;
    for (final p in parts.skip(1)) {
      if (p.length == 4) {
        script = p;
      } else {
        country = p;
      }
    }
    return Locale.fromSubtags(
      languageCode: parts.first,
      scriptCode: script,
      countryCode: country,
    );
  }
}
