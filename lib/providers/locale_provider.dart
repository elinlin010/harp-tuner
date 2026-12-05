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
      final parts = stored.split('_');
      final locale = parts.length == 2 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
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
      final key = (locale.countryCode?.isNotEmpty ?? false)
          ? '${locale.languageCode}_${locale.countryCode}'
          : locale.languageCode;
      await _prefs!.setString(_kLocaleKey, key);
    } catch (e) {
      debugPrint('LocaleNotifier: failed to save locale: $e');
    }
  }
}
