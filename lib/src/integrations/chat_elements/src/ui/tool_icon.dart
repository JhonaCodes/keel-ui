import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/keel_mark.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/integration_glyph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/tool_icon_presentation.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// El cuadrito de una fila de herramienta: de un vistazo, si fue una interna
/// (Bash, Read, Grep…), una que escribió (Edit, Write, en verde), una skill
/// (⚡ en latón), una de Keel (su marca) o una de un servicio MCP (su logo, o
/// sus iniciales si no se conoce). Qué ícono le toca a cada nombre lo decide
/// [ToolGlyphResolution], no este widget.
class ToolIcon extends StatelessWidget {
  const ToolIcon({
    super.key,
    required this.name,
    this.server = '',
    this.size = 18,
  });

  /// El nombre como lo reporta la CLI: `Bash`, `Skill`,
  /// `mcp__linear__get_issue`.
  final String name;

  /// El servidor MCP, si ya viene separado del nombre.
  final String server;
  final double size;

  @override
  Widget build(BuildContext context) =>
      switch (name.toToolGlyph(server: server)) {
        KeelToolGlyph() => KeelMark(size: size),
        ServiceInitialsGlyph(:final service) => IntegrationGlyph.forName(
          service,
          size: size,
        ),
        SymbolToolGlyph(:final icon, :final tone) => _GlyphSquare(
          icon: icon,
          tone: tone,
          size: size,
        ),
      };
}

/// Un ícono sobre el fondo de su familia.
class _GlyphSquare extends StatelessWidget {
  const _GlyphSquare({
    required this.icon,
    required this.tone,
    required this.size,
  });

  final IconData icon;
  final ToolGlyphTone tone;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: .center,
    decoration: ShapeDecoration(
      color: tone.background,
      shape: (size * 0.22).smoothBorder(),
    ),
    child: Icon(icon, size: size * 0.62, color: tone.foreground),
  );
}
