import 'dart:convert';
import 'dart:io';

import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/rules/service/rules_store.dart';
import 'package:path/path.dart' as path;
import 'registry.dart';

class CodingRules {
  const CodingRules(this.files, this.skipped);
  final Map<String, String> files;
  final List<String> skipped;
  String get fingerprint => digest(jsonEncode(files));
  String get prompt {
    final text = StringBuffer();
    for (final e in files.entries) {
      if (e.key.startsWith('Keel/')) {
        continue; // Keel already sends these with their activation mode.
      }
      if (text.length + e.value.length < 8000 &&
          !e.key.startsWith('.cursor/') &&
          !e.key.startsWith('.claude/') &&
          !e.key.startsWith('.github/instructions/')) {
        text.writeln('${e.key}\n${e.value}');
      } else {
        text.writeln(
          'Load relevant coding conventions on demand via workspace action coding, id=${e.key}. Respect file selectors.',
        );
      }
    }
    return text.isEmpty
        ? ''
        : 'Local project coding conventions, subject to workspace permissions:\n$text';
  }

  Json page(String id, int offset) {
    if (id.isEmpty) return {'sources': files.keys.toList(), 'skipped': skipped};
    final body = files[id];
    if (body == null || offset < 0 || offset > body.length) {
      return {'error': 'Unknown source or offset'};
    }
    final end = (offset + 6000).clamp(0, body.length);
    return {
      'source': id,
      'text': body.substring(offset, end),
      'next': end < body.length ? end : null,
    };
  }
}

class CodingRuleReader {
  final _pending = <String, Future<CodingRules>>{};
  Future<CodingRules> read(Project p, Binding b) {
    final key = '${b.scope}/${p.ruleNames.join(",")}';
    return _pending[key] ??= _scan(p, b).whenComplete(() {
      _pending.remove(key);
    });
  }

  Future<CodingRules> _scan(Project project, Binding b) async {
    final files = <String, String>{};
    final skipped = <String>[];
    if (project.ruleNames.isNotEmpty) {
      await RulesStore.instance.ready;
      for (final r in RulesStore.instance.data.rules.where(
        (r) => project.ruleNames.contains(r.name),
      )) {
        files['Keel/${r.name}'] =
            '${r.activation.name} ${r.globs.join(", ")}\n${r.content}';
      }
    }
    final root = b.root;
    if (project.workingDirectory.trim().isEmpty ||
        !path.isAbsolute(project.workingDirectory) ||
        root == path.rootPrefix(root)) {
      return CodingRules(files, ['Invalid root']);
    }
    final candidates = <String>[
      'AGENTS.md',
      'CLAUDE.md',
      '.github/copilot-instructions.md',
      'CONTRIBUTING.md',
      'CODING_STANDARDS.md',
      '.cursorrules',
      'analysis_options.yaml',
      '.editorconfig',
      'eslint.config.js',
      '.eslintrc.json',
      'rustfmt.toml',
      'clippy.toml',
      'docs/coding-standards.md',
    ];
    for (final dir in [
      '.cursor/rules',
      '.claude/rules',
      '.github/instructions',
    ]) {
      final directory = Directory(path.join(root, dir));
      try {
        if (!await directory.exists() ||
            !path.isWithin(root, await directory.resolveSymbolicLinks())) {
          continue;
        }
        final names = await directory
            .list(followLinks: false)
            .where(
              (f) =>
                  f is File && {'.md', '.mdc'}.contains(path.extension(f.path)),
            )
            .map((f) => path.relative(f.path, from: root))
            .take(40)
            .toList();
        candidates.addAll(names..sort());
      } on FileSystemException {
        skipped.add(dir);
      }
    }
    var bytes = 0;
    for (final name in candidates) {
      final f = File(path.join(root, name));
      try {
        if (!await f.exists()) continue;
        if (!path.isWithin(root, await f.resolveSymbolicLinks()) ||
            await f.length() > 262144 ||
            bytes > 1048576) {
          skipped.add(name);
          continue;
        }
        final value = (await f.readAsString()).trim();
        if (value.isEmpty) continue;
        if (RegExp(
          r'-----BEGIN .*PRIVATE KEY-----|(?:password|api[_-]?key|access_token)\s*[:=]\s*["\x27]?[a-z0-9_./+-]{12,}',
          caseSensitive: false,
        ).hasMatch(value)) {
          skipped.add(name);
          continue;
        }
        bytes += value.length;
        files[name] = value;
      } on Object {
        skipped.add(name);
      }
    }
    return CodingRules(Map.unmodifiable(files), List.unmodifiable(skipped));
  }
}
