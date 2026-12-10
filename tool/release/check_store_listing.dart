// Checks the store listing text before it is uploaded.
//
//   dart run tool/release/check_store_listing.dart
//
// The listing lives in store/listing/<app locale>/, one folder per app locale.
// Google Play and the App Store get the same text, so it must pass both
// stores' rules:
//   title.txt              both stores (Play title, App Store name)   ≤ 30
//   description.txt        both stores (Play full description)        ≤ 4000
//   short_description.txt  Google Play only                           ≤ 80
//   keywords.txt           App Store only, optional, comma-separated   ≤ 100
// Every file but keywords.txt must exist and be non-empty, with no ♭ ♮ ♯ (App Store Connect
// will not save them) and no emoji. Exits non-zero and lists every problem.
import 'dart:io';

import 'store_text.dart';

const fields = {
  'title.txt': 30,
  'short_description.txt': 80,
  'description.txt': 4000,
};

// Optional: a locale without it keeps the keywords set in App Store Connect.
const optionalFields = {'keywords.txt': 100};

void main() {
  final root = Directory('store/listing');
  final problems = <String>[];

  if (!root.existsSync()) {
    stderr.writeln('No store listing: ${root.path}/ does not exist.');
    exit(1);
  }

  for (final locale in appLocales) {
    for (final MapEntry(key: name, value: max) in {...fields, ...optionalFields}.entries) {
      final where = '$locale/$name';
      final file = File('${root.path}/$where');
      if (!file.existsSync()) {
        if (!optionalFields.containsKey(name)) problems.add('$where: missing');
        continue;
      }
      final text = file.readAsStringSync().trim();
      if (text.isEmpty) {
        problems.add('$where: empty');
        continue;
      }
      final length = text.runes.length;
      if (length > max) problems.add('$where: $length characters, the limit is $max');
      if (name != 'description.txt' && text.contains('\n')) {
        problems.add('$where: must be one line');
      }
      problems.addAll(forbiddenCharacterProblems(where, text));
    }
  }

  for (final entry in root.listSync()) {
    final name = entry.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (entry is! Directory || !appLocales.contains(name)) {
      problems.add('$name: not an app locale folder (expected ${appLocales.join(', ')})');
      continue;
    }
    for (final file in entry.listSync().whereType<File>()) {
      final fileName = file.uri.pathSegments.last;
      if (!fields.containsKey(fileName) && !optionalFields.containsKey(fileName)) {
        problems.add('$name/$fileName: not a listing field (expected ${[...fields.keys, ...optionalFields.keys].join(', ')})');
      }
    }
  }

  if (problems.isEmpty) {
    stdout.writeln('Store listing: OK (${appLocales.length} locales)');
    return;
  }
  stderr.writeln('Store listing has ${problems.length} problem(s):');
  for (final p in problems) {
    stderr.writeln('  - $p');
  }
  exit(1);
}
