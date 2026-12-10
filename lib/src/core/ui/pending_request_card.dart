import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/markdown_text.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// Dónde vive la tarjeta, y con eso su aspecto.
enum PendingRequestCardStyle {
  /// Franja a lo ancho, pegada sobre el composer de una sesión, en verde.
  docked,

  /// Tarjeta chica con esquina suave y borde dorado, flotando sobre el hilo.
  floating,
}

/// Lo que un agente te pide y sin lo cual no sigue —una pregunta, un permiso,
/// la aprobación de un paso—, con la altura acotada SIEMPRE.
///
/// Antes cada tarjeta crecía con el pedido: una pregunta de varios párrafos
/// ocupaba la pantalla entera, el hilo dejaba de tener alto y el campo para
/// contestar quedaba fuera de la ventana. Acá el pedido se corta a
/// [maxBodyLines] renglones y, si no entra, «Ver completo» lo abre entero en
/// el panel lateral, que se desplaza. Los controles para contestar
/// ([actions]) quedan siempre a la vista: en la tarjeta y también en el
/// panel, para contestar desde ahí.
///
/// [actions] es el MISMO widget en los dos lugares: sus callbacks son los de
/// quien arma la tarjeta, así que contestar desde el panel pasa por las
/// mismas llamadas al ViewModel. Cuando quien la arma marca [isAnswered], el
/// panel se cierra solo; y si la tarjeta se va —el pedido se resolvió por
/// otro lado— también.
class PendingRequestCard extends StatefulWidget {
  const PendingRequestCard({
    super.key,
    required this.icon,
    required this.title,
    required this.actions,
    required this.isAnswered,
    this.style = PendingRequestCardStyle.floating,
    this.label,
    this.body = '',
    this.isVerbatim = false,
    this.maxBodyLines = 3,
  });

  final IconData icon;

  /// Quién pide y qué: «@agente · Necesita una decisión tuya».
  final String title;

  /// Los controles para contestar: botones, opciones, el campo de texto.
  final Widget actions;

  /// Ya se contestó: cierra el panel de «Ver completo» si está abierto.
  final bool isAnswered;

  final PendingRequestCardStyle style;

  /// Rótulo chico antes del título («ESPERÁNDOTE»).
  final String? label;

  /// El pedido en sí, en markdown salvo que [isVerbatim].
  final String body;

  /// El pedido es texto literal —un comando, una ruta— y no markdown: en el
  /// panel se muestra tal cual, sin que un `*` o un `_` lo reinterpreten.
  final bool isVerbatim;

  final int maxBodyLines;

  @override
  State<PendingRequestCard> createState() => _PendingRequestCardState();
}

class _PendingRequestCardState extends State<PendingRequestCard> {
  /// El navigator del panel abierto; nulo si no hay panel.
  NavigatorState? _openPanel;

  Future<void> _showFull() async {
    _openPanel = Navigator.of(context, rootNavigator: true);
    await showFormPanel<void>(
      context,
      child: PendingRequestPanel(
        title: widget.title,
        body: widget.body,
        isVerbatim: widget.isVerbatim,
        actions: widget.actions,
      ),
    );
    _openPanel = null;
  }

  /// Después del frame: se llega acá desde `didUpdateWidget` o `dispose`,
  /// cuando el árbol todavía se está armando y el navigator no se toca.
  void _closePanel() {
    final navigator = _openPanel;
    _openPanel = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator?.mounted ?? false) navigator?.pop();
    });
  }

  @override
  void didUpdateWidget(PendingRequestCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnswered && !oldWidget.isAnswered) _closePanel();
  }

  @override
  void dispose() {
    _closePanel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _PendingRequestContent(
      style: widget.style,
      icon: widget.icon,
      label: widget.label,
      title: widget.title,
      body: widget.body,
      maxBodyLines: widget.maxBodyLines,
      actions: widget.actions,
      onShowFull: _showFull,
    );
    return switch (widget.style) {
      .docked => _DockedFrame(child: content),
      .floating => _FloatingFrame(child: content),
    };
  }
}

/// Franja a lo ancho sobre el composer, con el tinte verde de «te espera».
class _DockedFrame extends StatelessWidget {
  const _DockedFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.added.withValues(alpha: 0.35),
    child: Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: child,
    ),
  );
}

/// Tarjeta flotante sobre el hilo, con el borde dorado de los permisos.
class _FloatingFrame extends StatelessWidget {
  const _FloatingFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: AppColors.raise,
          shape: 16.smoothBorder(
            side: BorderSide(color: AppColors.brass.withValues(alpha: 0.3)),
          ),
        ),
        child: child,
      ),
    ),
  );
}

class _PendingRequestContent extends StatelessWidget {
  const _PendingRequestContent({
    required this.style,
    required this.icon,
    required this.label,
    required this.title,
    required this.body,
    required this.maxBodyLines,
    required this.actions,
    required this.onShowFull,
  });

  final PendingRequestCardStyle style;
  final IconData icon;
  final String? label;
  final String title;
  final String body;
  final int maxBodyLines;
  final Widget actions;
  final VoidCallback onShowFull;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    mainAxisSize: .min,
    children: [
      Row(
        children: [
          Icon(icon, size: style.iconSize, color: style.accent),
          SizedBox(width: style.iconGap),
          if (label case final label?) _RequestLabel(label),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: .ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12.5,
                fontWeight: .w600,
              ),
            ),
          ),
        ],
      ),
      if (body.isNotEmpty) ...[
        const SizedBox(height: 6),
        PendingRequestBody(
          body: body,
          maxLines: maxBodyLines,
          onShowFull: onShowFull,
        ),
      ],
      SizedBox(height: style.actionsGap),
      actions,
    ],
  );
}

class _RequestLabel extends StatelessWidget {
  const _RequestLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: Text(
      label,
      style: const TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: 10,
        letterSpacing: 1.1,
        color: AppColors.inkFaint,
      ),
    ),
  );
}

/// El pedido cortado a [maxLines], y «Ver completo» solo si de verdad no
/// entra. Medir si el texto desborda el ancho que tiene es presentación: el
/// mismo pedido entra entero en una ventana ancha y no en una angosta.
class PendingRequestBody extends StatelessWidget {
  const PendingRequestBody({
    super.key,
    required this.body,
    required this.maxLines,
    required this.onShowFull,
  });

  static const _style = TextStyle(color: AppColors.ink, fontSize: 13);

  final String body;
  final int maxLines;
  final VoidCallback onShowFull;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(
          text: body,
          style: DefaultTextStyle.of(context).style.merge(_style),
        ),
        maxLines: maxLines,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final isClamped = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(body, maxLines: maxLines, overflow: .ellipsis, style: _style),
          if (isClamped) _ShowFullButton(onPressed: onShowFull),
        ],
      );
    },
  );
}

class _ShowFullButton extends StatelessWidget {
  const _ShowFullButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      visualDensity: .compact,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    icon: const Icon(Icons.open_in_full_rounded, size: 14),
    label: Text(AppLocalizations.of(context).pendingRequestSeeFull),
  );
}

/// El pedido entero, en el panel lateral que se desplaza, con los mismos
/// controles para contestar fijos abajo.
class PendingRequestPanel extends StatelessWidget {
  const PendingRequestPanel({
    super.key,
    required this.title,
    required this.body,
    required this.isVerbatim,
    required this.actions,
  });

  final String title;
  final String body;
  final bool isVerbatim;
  final Widget actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Column(
      children: [
        Expanded(
          child: SelectionArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              children: [
                switch (isVerbatim) {
                  true => Text(
                    body,
                    style: const TextStyle(
                      fontFamily: AppFonts.mono,
                      fontSize: 12.5,
                      color: AppColors.ink,
                    ),
                  ),
                  false => MarkdownText(body, color: AppColors.ink),
                },
              ],
            ),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.rule)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: actions,
        ),
      ],
    ),
  );
}

/// Medidas y color de acento de cada estilo.
extension _PendingRequestCardStyleTokens on PendingRequestCardStyle {
  Color get accent => switch (this) {
    .docked => AppColors.added,
    .floating => AppColors.brass,
  };

  double get iconSize => switch (this) {
    .docked => 16,
    .floating => 18,
  };

  double get iconGap => switch (this) {
    .docked => 8,
    .floating => 10,
  };

  double get actionsGap => switch (this) {
    .docked => 8,
    .floating => 12,
  };
}
