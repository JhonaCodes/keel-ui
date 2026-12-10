import 'package:flutter/material.dart';
import 'package:flutter_highlight/themes/atom-one-light.dart';
import 'package:highlight/highlight.dart' show highlight, Node;
import 'package:highlight/languages/all.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/model/code_builtin_types.dart';

/// One highlighted token: [text] styled by highlight.js class [className]
/// (null means "no specific token class", i.e. plain text).
class HlSpan {
  final String text;
  final String? className;

  const HlSpan(this.text, this.className);
}

/// The token classes Keel adds on top of highlight.js: a class name where it
/// is declared, a project type, a type the language ships with, a field.
abstract final class CodeTokens {
  static const classTitle = 'keel-class-title';
  static const type = 'keel-type';
  static const builtinType = 'keel-builtin-type';
  static const field = 'keel-field';
}

const _keyword = TextStyle(color: AppColors.codeKeyword);
const _string = TextStyle(color: AppColors.codeString);
const _number = TextStyle(color: AppColors.codeNumber);
const _comment = TextStyle(
  color: AppColors.codeComment,
  fontStyle: FontStyle.italic,
);
const _annotation = TextStyle(color: AppColors.codeAnnotation);
const _function = TextStyle(color: AppColors.codeFunction);
const _field = TextStyle(color: AppColors.codeField);
const _type = TextStyle(color: AppColors.codeType);
const _builtinType = TextStyle(color: AppColors.codeBuiltinType);

/// Darcula, the Android Studio theme, keyed by highlight.js token class.
const darculaCodeTheme = <String, TextStyle>{
  'root': TextStyle(color: AppColors.codePlain),
  'keyword': _keyword,
  'selector-tag': _keyword,
  'literal': _keyword,
  'section': _keyword,
  'name': _keyword,
  'string': _string,
  'regexp': _string,
  'symbol': _string,
  'number': _number,
  'comment': _comment,
  'quote': _comment,
  'doctag': _comment,
  'meta': _annotation,
  'meta-keyword': _annotation,
  'title': _function,
  'built_in': _function,
  'attr': _field,
  'attribute': _field,
  'variable': _field,
  'template-variable': _field,
  'type': _type,
  CodeTokens.classTitle: _type,
  CodeTokens.type: _type,
  CodeTokens.builtinType: _builtinType,
  CodeTokens.field: _field,
  'addition': TextStyle(color: AppColors.added),
  'deletion': TextStyle(color: AppColors.removed),
  'emphasis': TextStyle(fontStyle: FontStyle.italic),
  'strong': TextStyle(fontWeight: FontWeight.bold),
};

/// highlight.js theme keyed by token class name, picked for [brightness]:
/// Darcula on the dark app.
Map<String, TextStyle> codeHighlightTheme(Brightness brightness) =>
    brightness == Brightness.dark ? darculaCodeTheme : atomOneLightTheme;

/// Every name highlight.js answers to, aliases included. Anything else is
/// painted by [_plainTokens].
final Set<String> _knownLanguages = {
  for (final entry in allLanguages.entries) ...[
    entry.key,
    ...?entry.value.aliases,
  ],
};

/// Parses [source] as [language] once and splits the resulting token tree
/// into one token list per source line, so diff/editor views can render
/// real syntax colors per line without re-parsing on every rebuild.
///
/// A language highlight.js does not know still gets its strings, numbers
/// and comments colored.
List<List<HlSpan>> highlightLines(String source, String language) {
  if (language == 'plaintext' || !_knownLanguages.contains(language)) {
    return [for (final line in source.split('\n')) _plainTokens(line)];
  }
  final lineCount = source.isEmpty ? 1 : '\n'.allMatches(source).length + 1;
  final lines = List.generate(lineCount, (_) => <HlSpan>[]);
  var lineIndex = 0;

  void walk(Node node, String? inheritedClassName) {
    final className = switch ((node.className, inheritedClassName)) {
      ('title', 'class') => CodeTokens.classTitle,
      // A doc comment parses its text as markdown: it stays a comment.
      (_, 'comment') => 'comment',
      (final String own, _) => own,
      (null, final inherited) => inherited,
    };
    final value = node.value;
    final children = node.children;
    if (value != null) {
      final parts = value.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].isNotEmpty && lineIndex < lines.length) {
          lines[lineIndex].add(HlSpan(parts[i], className));
        }
        if (i != parts.length - 1 && lineIndex < lines.length - 1) {
          lineIndex++;
        }
      }
    } else if (children != null) {
      for (final child in children) {
        walk(child, className);
      }
    }
  }

  final nodes = highlight.parse(source, language: language).nodes;
  if (nodes != null) {
    for (final node in nodes) {
      walk(node, null);
    }
  }
  final builtins = codeBuiltinTypesOf(language);
  return [for (final line in lines) _refine(line, builtins)];
}

/// One line of [language], highlighted on its own.
List<HlSpan> highlightCodeLine(String line, String language) {
  try {
    return highlightLines(line, language).first;
  } on Object {
    return [HlSpan(line, null)];
  }
}

/// Token classes whose words Keel looks at again: highlight.js leaves type
/// names, calls and fields as plain text in most languages.
const _refinable = {
  null,
  'keyword',
  'built_in',
  'type',
  'title',
  'params',
  'class',
  'function',
};

final _identifier = RegExp(r'[A-Za-z_]\w*');

/// Splits the plain words of [spans] into types, built-in types, calls and
/// fields. The text is never changed, only its classes.
List<HlSpan> _refine(List<HlSpan> spans, Set<String> builtins) => [
  for (final span in spans)
    if (_refinable.contains(span.className))
      ..._refineSpan(span, builtins)
    else
      span,
];

List<HlSpan> _refineSpan(HlSpan span, Set<String> builtins) {
  final text = span.text;
  final out = <HlSpan>[];
  var cursor = 0;
  for (final match in _identifier.allMatches(text)) {
    if (match.start > cursor) {
      out.add(HlSpan(text.substring(cursor, match.start), span.className));
    }
    final word = match[0] ?? '';
    final rest = text.substring(match.end);
    out.add(HlSpan(word, _classOf(word, span.className, rest, builtins)));
    cursor = match.end;
  }
  if (cursor < text.length) {
    out.add(HlSpan(text.substring(cursor), span.className));
  }
  return out;
}

final _typeName = RegExp(r'^_?[A-Z]\w*[a-z]\w*$');
final _privateField = RegExp(r'^_[a-z]\w*$');
final _callNext = RegExp(r'^\s*\(');

String? _classOf(
  String word,
  String? className,
  String rest,
  Set<String> builtins,
) {
  if (builtins.contains(word)) return CodeTokens.builtinType;
  if (className == 'keyword' || className == 'title') return className;
  if (_typeName.hasMatch(word)) return CodeTokens.type;
  if (_callNext.hasMatch(rest)) return 'title';
  if (_privateField.hasMatch(word)) return CodeTokens.field;
  return className;
}

final _plainToken = RegExp(
  r'''(//.*$|(?<=^|\s)#.*$|/\*.*?(?:\*/|$))'''
  r'''|("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|`(?:[^`\\]|\\.)*`)'''
  r'''|(\b\d+(?:\.\d+)?\b)''',
);

/// Strings, numbers and comments of a line in a language nobody named.
List<HlSpan> _plainTokens(String line) {
  final out = <HlSpan>[];
  var cursor = 0;
  for (final match in _plainToken.allMatches(line)) {
    if (match.start > cursor) {
      out.add(HlSpan(line.substring(cursor, match.start), null));
    }
    final className = switch (match) {
      _ when match[1] != null => 'comment',
      _ when match[2] != null => 'string',
      _ => 'number',
    };
    out.add(HlSpan(match[0] ?? '', className));
    cursor = match.end;
  }
  if (cursor < line.length) out.add(HlSpan(line.substring(cursor), null));
  return out;
}

/// Renders one already-computed line of [HlSpan]s as [TextSpan]s under
/// [theme]. Empty lines still need a span so the row keeps its line height.
List<TextSpan> renderHighlightedLine(
  List<HlSpan> spans,
  Map<String, TextStyle> theme,
) {
  if (spans.isEmpty) return const [TextSpan(text: '')];
  return [
    for (final span in spans)
      TextSpan(
        text: span.text,
        style: span.className == null ? null : theme[span.className],
      ),
  ];
}

/// Highlights the lines of one file as they come into view and keeps them:
/// a long diff only ever pays for the rows that were drawn.
class CodeLineHighlighter {
  CodeLineHighlighter(this.language);

  final String language;
  final _lines = <String, List<HlSpan>>{};

  List<HlSpan> spansOf(String line) =>
      _lines[line] ??= highlightCodeLine(line, language);
}
