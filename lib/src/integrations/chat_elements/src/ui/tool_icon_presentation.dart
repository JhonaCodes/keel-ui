import 'package:flutter/material.dart';
import 'package:simple_icons/simple_icons.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// La familia de una herramienta, que decide el fondo y el color del ícono:
/// las internas en gris, las que escriben en verde, las skills en latón y
/// las de un servidor MCP en el azul de la paleta.
enum ToolGlyphTone { internal, edit, skill, service }

extension ToolGlyphTonePresentation on ToolGlyphTone {
  Color get background => switch (this) {
    ToolGlyphTone.internal => AppColors.raise,
    ToolGlyphTone.edit => ThreadTones.addedFill,
    ToolGlyphTone.skill => ThreadTones.brassFill,
    ToolGlyphTone.service => ThreadTones.serviceFill,
  };

  Color get foreground => switch (this) {
    ToolGlyphTone.internal => AppColors.inkSoft,
    ToolGlyphTone.edit => AppColors.added,
    ToolGlyphTone.skill => AppColors.brass,
    ToolGlyphTone.service => ThreadTones.serviceInk,
  };
}

/// Qué se dibuja en el cuadrito de una herramienta.
sealed class ToolGlyph {
  const ToolGlyph();
}

/// Un ícono sobre el fondo de su familia: los de Material para las
/// internas, el logo de la marca para un servicio conocido.
final class SymbolToolGlyph extends ToolGlyph {
  const SymbolToolGlyph(this.icon, this.tone);

  final IconData icon;
  final ToolGlyphTone tone;
}

/// Las herramientas de Keel mismo (keelai-actions, keel_*): llevan su marca.
final class KeelToolGlyph extends ToolGlyph {
  const KeelToolGlyph();
}

/// Un servidor MCP sin logo conocido: sus iniciales, como en el catálogo.
final class ServiceInitialsGlyph extends ToolGlyph {
  const ServiceInitialsGlyph(this.service);

  final String service;
}

/// De un nombre de herramienta a su ícono. El nombre llega como lo reporta
/// la CLI: `Bash`, `Read`, `Skill`, o `mcp__<servidor>__<tool>` para un MCP
/// (o el servidor por separado, si ya viene partido).
///
/// Los logos de marca son de `simple_icons` (CC0, empaquetados como fuente):
/// se dibujan sin salir a la red. Slack no está —Simple Icons lo retiró a
/// pedido de la marca— y cae en las iniciales, como cualquier servicio que
/// no esté en la lista.
extension ToolGlyphResolution on String {
  static const _mcpPrefix = 'mcp';
  static const _separator = '__';
  static const _keelPrefix = 'keel';
  static final _nonAlphanumeric = RegExp('[^a-z0-9]');

  /// Lo que la CLI antepone al servidor según de dónde vino
  /// (`claude_ai_Slack`, `plugin_github_github`): las iniciales son las del
  /// servicio, no las del prefijo.
  static final _hostPrefix = RegExp(
    r'^(claude_ai_|plugin_)',
    caseSensitive: false,
  );

  /// Más específico primero: `googledrive` antes que `google`, `jira` antes
  /// que `atlassian`. Se busca dentro del nombre normalizado del servidor,
  /// así que `claude_ai_Linear` y `plugin_github_github` también se
  /// reconocen.
  static const _brands = <(String, IconData)>[
    ('linear', SimpleIcons.linear),
    ('github', SimpleIcons.github),
    ('gitlab', SimpleIcons.gitlab),
    ('sentry', SimpleIcons.sentry),
    ('jira', SimpleIcons.jira),
    ('confluence', SimpleIcons.confluence),
    ('atlassian', SimpleIcons.atlassian),
    ('figma', SimpleIcons.figma),
    ('notion', SimpleIcons.notion),
    ('supabase', SimpleIcons.supabase),
    ('firebase', SimpleIcons.firebase),
    ('gmail', SimpleIcons.gmail),
    ('googledrive', SimpleIcons.googledrive),
    ('gdrive', SimpleIcons.googledrive),
    ('googlecalendar', SimpleIcons.googlecalendar),
    ('googlecloud', SimpleIcons.googlecloud),
    ('gcp', SimpleIcons.googlecloud),
    ('google', SimpleIcons.google),
    ('stripe', SimpleIcons.stripe),
    ('vercel', SimpleIcons.vercel),
    ('cloudflare', SimpleIcons.cloudflare),
    ('docker', SimpleIcons.docker),
    ('postgres', SimpleIcons.postgresql),
    ('mysql', SimpleIcons.mysql),
    ('sqlite', SimpleIcons.sqlite),
    ('mongodb', SimpleIcons.mongodb),
    ('redis', SimpleIcons.redis),
    ('discord', SimpleIcons.discord),
    ('trello', SimpleIcons.trello),
    ('asana', SimpleIcons.asana),
    ('clickup', SimpleIcons.clickup),
    ('airtable', SimpleIcons.airtable),
    ('hubspot', SimpleIcons.hubspot),
    ('shopify', SimpleIcons.shopify),
    ('paypal', SimpleIcons.paypal),
    ('netlify', SimpleIcons.netlify),
    ('railway', SimpleIcons.railway),
    ('digitalocean', SimpleIcons.digitalocean),
    ('zoho', SimpleIcons.zoho),
    ('resend', SimpleIcons.resend),
    ('npm', SimpleIcons.npm),
  ];

  ToolGlyph toToolGlyph({String server = ''}) {
    final parts = split(_separator);
    final isMcpName = parts.length >= 3 && parts.first == _mcpPrefix;
    final service = switch ((server, isMcpName)) {
      ('', true) => parts[1],
      ('', false) => '',
      _ => server,
    };
    final tool = isMcpName ? parts.sublist(2).join(_separator) : this;
    final normalizedService = service.toLowerCase().replaceAll(
      _nonAlphanumeric,
      '',
    );

    if (normalizedService.startsWith(_keelPrefix) ||
        tool.toLowerCase().startsWith('${_keelPrefix}_')) {
      return const KeelToolGlyph();
    }
    if (normalizedService.isEmpty) return tool._internalGlyph();
    return switch (_brands
        .where((brand) => normalizedService.contains(brand.$1))
        .firstOrNull) {
      (_, final IconData icon) => SymbolToolGlyph(icon, ToolGlyphTone.service),
      null => ServiceInitialsGlyph(service.replaceFirst(_hostPrefix, '')),
    };
  }

  /// Las herramientas de la CLI. Se compara en minúsculas porque Claude
  /// escribe `Bash` y Codex `shell` / `apply_patch` para lo mismo.
  ToolGlyph _internalGlyph() => switch (toLowerCase()) {
    'skill' => const SymbolToolGlyph(Icons.bolt, ToolGlyphTone.skill),
    'edit' || 'multiedit' || 'write' || 'notebookedit' || 'apply_patch' =>
      const SymbolToolGlyph(Icons.edit_outlined, ToolGlyphTone.edit),
    'bash' || 'bashoutput' || 'killshell' || 'shell' || 'exec_command' =>
      // `>_` de terminal: el ▸ se confundía con la flecha de desplegar.
      const SymbolToolGlyph(Icons.terminal, ToolGlyphTone.internal),
    'read' ||
    'read_file' => const SymbolToolGlyph(Icons.notes, ToolGlyphTone.internal),
    'grep' ||
    'search' => const SymbolToolGlyph(Icons.search, ToolGlyphTone.internal),
    'glob' || 'ls' || 'list_dir' => const SymbolToolGlyph(
      Icons.folder_open_outlined,
      ToolGlyphTone.internal,
    ),
    'webfetch' => const SymbolToolGlyph(Icons.public, ToolGlyphTone.internal),
    'websearch' || 'web_search' => const SymbolToolGlyph(
      Icons.travel_explore,
      ToolGlyphTone.internal,
    ),
    'task' || 'agent' => const SymbolToolGlyph(
      Icons.subdirectory_arrow_right,
      ToolGlyphTone.internal,
    ),
    'todowrite' || 'update_plan' => const SymbolToolGlyph(
      Icons.checklist,
      ToolGlyphTone.internal,
    ),
    _ => const SymbolToolGlyph(Icons.build_outlined, ToolGlyphTone.internal),
  };
}
