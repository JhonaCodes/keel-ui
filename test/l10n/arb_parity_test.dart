import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The three catalogs have to carry the same keys. Nothing else enforces it:
/// `flutter gen-l10n` fills a missing Spanish key with the English string and
/// says nothing, so a half-translated feature ships looking translated. That is
/// exactly how the rail ended up in English while the sidebar next to it stayed
/// in Spanish.
void main() {
  Map<String, dynamic> load(String name) =>
      jsonDecode(File('lib/l10n/$name').readAsStringSync())
          as Map<String, dynamic>;

  Set<String> keysOf(Map<String, dynamic> arb) =>
      arb.keys.where((key) => !key.startsWith('@')).toSet();

  late Map<String, dynamic> en;
  late Map<String, dynamic> es;
  late Map<String, dynamic> esCo;

  setUpAll(() {
    en = load('app_en.arb');
    es = load('app_es.arb');
    esCo = load('app_es_CO.arb');
  });

  test('every catalog declares the same keys', () {
    final english = keysOf(en);
    expect(
      keysOf(es).difference(english),
      isEmpty,
      reason: 'app_es.arb declares keys app_en.arb does not',
    );
    expect(
      english.difference(keysOf(es)),
      isEmpty,
      reason: 'app_es.arb is missing keys; gen-l10n would fall back to English',
    );
    expect(
      english.difference(keysOf(esCo)),
      isEmpty,
      reason: 'app_es_CO.arb is missing keys',
    );
  });

  test('no key is left empty', () {
    for (final arb in [en, es, esCo]) {
      for (final key in keysOf(arb)) {
        expect(
          (arb[key] as String).trim(),
          isNotEmpty,
          reason: '$key is empty',
        );
      }
    }
  });

  test('the text of a plural branch is not taken for a placeholder', () {
    expect(
      _placeholdersOf('{count, plural, =1 {falla} other {fallan}} de {total}'),
      {'count', 'total'},
    );
    expect(_placeholdersOf('{count, plural, =1 {una} other {{count} de {n}}}'), {
      'count',
      'n',
    });
  });

  test('placeholders match between English and Spanish', () {
    for (final key in keysOf(en)) {
      expect(
        _placeholdersOf(es[key] as String),
        _placeholdersOf(en[key] as String),
        reason: '$key uses different placeholders in Spanish',
      );
    }
  });
}

/// The argument names an ICU message reads.
///
/// The braces of a plural or select branch hold translated text, not an
/// argument: in `{count, plural, =1 {falla} other {fallan}} de {total}` the
/// names are `count` and `total`, whatever words the branches use.
Set<String> _placeholdersOf(String message) {
  final names = <String>{};
  final argument = RegExp(r'\{\s*(\w+)\s*(,|\})');
  var index = 0;

  void readMessage() {
    while (index < message.length && message[index] != '}') {
      if (message[index] != '{') {
        index++;
        continue;
      }
      final match = argument.matchAsPrefix(message, index);
      if (match == null) {
        throw FormatException('Malformed ICU message', message, index);
      }
      names.add(match.group(1)!);
      index = match.end;
      if (match.group(2) == '}') continue;

      // `{name, plural, selector {message} …}`: each branch is a message of
      // its own, with its own arguments.
      while (index < message.length && message[index] != '}') {
        if (message[index] == '{') {
          index++;
          readMessage();
        }
        index++;
      }
      index++;
    }
  }

  readMessage();
  return names;
}
