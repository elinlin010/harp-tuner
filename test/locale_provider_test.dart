import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/providers/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Locale> _loadedLocale(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final c = ProviderContainer();
  addTearDown(c.dispose);
  c.read(localeProvider);
  // _load() is async: let SharedPreferences resolve.
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  return c.read(localeProvider);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a saved supported language is restored', () async {
    expect(await _loadedLocale({'app_locale': 'zh_TW'}), const Locale('zh', 'TW'));
    expect(await _loadedLocale({'app_locale': 'pl'}), const Locale('pl'));
  });

  test('a saved language the app no longer offers falls back to English', () async {
    // Russian shipped in 1.5.3 and was removed afterwards.
    expect(await _loadedLocale({'app_locale': 'ru'}), const Locale('en'));
  });

  test('Serbian keeps its Latin script across launches', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(localeProvider.notifier)
        .setLocale(const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'sr_Latn');
    expect(await _loadedLocale({'app_locale': 'sr_Latn'}),
        const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'));
  });
}
