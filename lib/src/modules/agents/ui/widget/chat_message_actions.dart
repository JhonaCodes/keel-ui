import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// La fila de acciones discretas bajo una respuesta: copiar, regenerar,
/// reintentar. Íconos de 14 en botones de 28, tinta suave, sin marco: están
/// para cuando se los busca, no para competir con el texto.
class ChatMessageActions extends StatelessWidget {
  const ChatMessageActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: children);
  }
}

/// Un botón de la fila de acciones: 28×28, radio 6, ícono de 14.
class ChatActionButton extends StatefulWidget {
  const ChatActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.hoverColor = AppColors.panel,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// El fondo con el puntero encima. El del panel sobre el fondo de la
  /// sesión; sobre una columna que ya es panel hace falta un paso más claro.
  final Color hoverColor;

  /// Tinta fija del ícono, para confirmar algo (el tilde de «copiado»).
  final Color? color;

  @override
  State<ChatActionButton> createState() => _ChatActionButtonState();
}

class _ChatActionButtonState extends State<ChatActionButton> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final color =
        widget.color ?? (_hovering ? AppColors.ink : AppColors.inkSoft);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovering ? widget.hoverColor : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(widget.icon, size: 14, color: color),
          ),
        ),
      ),
    );
  }
}

/// Copia [text] al portapapeles y confirma con un tilde durante dos
/// segundos.
class ChatCopyButton extends StatefulWidget {
  const ChatCopyButton({
    super.key,
    required this.text,
    this.hoverColor = AppColors.panel,
  });

  final String text;
  final Color hoverColor;

  @override
  State<ChatCopyButton> createState() => _ChatCopyButtonState();
}

class _ChatCopyButtonState extends State<ChatCopyButton> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return ChatActionButton(
      icon: _copied ? Icons.check : Icons.copy_outlined,
      tooltip: _copied ? t.chatCopied : t.chatCopy,
      hoverColor: widget.hoverColor,
      color: _copied ? AppColors.added : null,
      onPressed: () => unawaited(_copy()),
    );
  }
}
