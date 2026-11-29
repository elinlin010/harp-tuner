// Checks the store release notes for one build before they are uploaded.
//
//   dart run tool/release/check_release_notes.dart            # build from pubspec.yaml
//   dart run tool/release/check_release_notes.dart 35         # a given build
//
// Notes live in store/release_notes/<build>/<locale>.txt, one file per app
// locale. The same text goes to Google Play and the App Store, so it must pass
// both stores' rules:
//   - every app locale has a non-empty note
//   - at most 500 characters (Google Play's limit; the App Store allows 4000)
//   - no ♭ ♮ ♯ (App Store Connect will not save them; write "Ab", not "A♭")
//   - no emoji or other pictographic symbols
// Exits non-zero and lists every problem if any check fails.
import 'dart:io';

const locales = ['en', 'de', 'fr', 'it', 'zh', 'zh_TW'];
const maxLength = 500;

// U+266D–U+266F (♭ ♮ ♯) and the pictographic ranges App Store Connect rejects.
final forbidden = RegExp(
  r'[♭-♯]'
  r'|[☀-➿]'
  r'|[⬀-⯿]'
  r'|️'
  r'|[\u{1F000}-\u{1FAFF}]',
  unicode: true,
);

void main(List<String> args) {
  final build = args.isNotEmpty ? args.first : _pubspecBuild();
  final dir = Directory('store/release_notes/$build');
  final problems = <String>[];

  if (!dir.existsSync()) {
    stderr.writeln('No release notes: ${dir.path}/ does not exist.');
    exit(1);
  }

  for (final locale in locales) {
    final file = File('${dir.path}/$locale.txt');
    if (!file.existsSync()) {
      problems.add('$locale.txt: missing');
      continue;
    }
    final text = file.readAsStringSync().trim();
    if (text.isEmpty) {
      problems.add('$locale.txt: empty');
      continue;
    }
    final length = text.runes.length;
    if (length > maxLength) {
      problems.add('$locale.txt: $length characters, Google Play allows $maxLength');
    }
    for (final match in forbidden.allMatches(text)) {
      final char = match.group(0)!;
      final code = char.runes.first.toRadixString(16).toUpperCase().padLeft(4, '0');
      problems.add('$locale.txt: "$char" (U+$code) is not allowed in store text');
    }
  }

  final extra = dir
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((name) => !locales.map((l) => '$l.txt').contains(name));
  for (final name in extra) {
    problems.add('$name: not an app locale (expected ${locales.map((l) => '$l.txt').join(', ')})');
  }

  if (problems.isEmpty) {
    stdout.writeln('Release notes for build $build: OK (${locales.length} locales)');
    return;
  }
  stderr.writeln('Release notes for build $build have ${problems.length} problem(s):');
  for (final p in problems) {
    stderr.writeln('  - $p');
  }
  exit(1);
}

String _pubspecBuild() {
  final match = RegExp(r'^version:\s*\S+\+(\d+)', multiLine: true)
      .firstMatch(File('pubspec.yaml').readAsStringSync());
  if (match == null) {
    stderr.writeln('pubspec.yaml has no version: x.y.z+build line.');
    exit(1);
  }
  return match.group(1)!;
}
