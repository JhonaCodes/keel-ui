import 'package:flutter/material.dart';

import 'package:keel_core/integrations/chat_references/chat_references.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/chat_reference_composer_field.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';

/// De qué color envía un compositor.
///
/// Los dos compositores de la ventana tienen que distinguirse siempre: el
/// de la sesión cambia el rumbo del flujo y envía en dorado ([primary]); el
/// de Keel AI conversa y envía en claro ([quiet]).
enum ChatSendTone { primary, quiet }

/// Las referencias que la píldora ofrece como fichas. Tocar una inserta su
/// símbolo donde está el cursor y abre la lista de sugerencias, igual que
/// tipearlo.
enum ChatComposerTrigger {
  agent('@'),
  directory('/'),
  skill(r'$');

  const ChatComposerTrigger(this.symbol);

  final String symbol;
}

/// El compositor en píldora: el texto arriba, y abajo una fila con adjuntar,
/// las fichas, lo que el que la usa agregue y el envío redondo a la derecha.
///
/// El borde se pone dorado mientras el campo tiene el foco: con dos
/// compositores en la misma ventana, así se ve en cuál vas a escribir.
class ChatComposerBox extends StatefulWidget {
  const ChatComposerBox({
    super.key,
    required this.controller,
    required this.scope,
    required this.onSend,
    required this.hintText,
    required this.trailing,
    this.suggestionsResolver,
    this.enabled = true,
    this.focusNode,
    this.label,
    this.onAttach,
    this.triggers = const [],
    this.tools = const [],
    this.compact = false,
  });

  final TextEditingController controller;
  final ChatReferenceScope scope;
  final VoidCallback onSend;
  final String hintText;

  /// El envío —y el detener, mientras hay un turno corriendo—, pegados al
  /// borde derecho de la fila.
  final List<Widget> trailing;
  final ChatReferenceSuggestionsResolver? suggestionsResolver;
  final bool enabled;

  /// El foco del campo, si quien la monta necesita dárselo (una sugerencia
  /// de la conversación vacía). Sin él la píldora usa uno propio.
  final FocusNode? focusNode;

  /// Una etiqueta antes del texto, dentro de la píldora: «✦ Keel AI».
  final Widget? label;

  /// Adjuntar. Sin callback no se muestra el clip.
  final VoidCallback? onAttach;
  final List<ChatComposerTrigger> triggers;

  /// Fichas propias de cada compositor, después de las de referencia: el
  /// modo plan, el contexto, el modelo.
  final List<Widget> tools;

  /// Columna angosta: radios y márgenes más chicos.
  final bool compact;

  @override
  State<ChatComposerBox> createState() => _ChatComposerBoxState();
}

class _ChatComposerBoxState extends State<ChatComposerBox> {
  FocusNode? _ownFocusNode;
  bool _focused = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(ChatComposerBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    final previous = oldWidget.focusNode ?? _ownFocusNode;
    previous?.removeListener(_onFocusChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus == _focused) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  /// Pone el símbolo de la ficha donde está el cursor y le devuelve el foco
  /// al campo para seguir escribiendo el nombre.
  void _insertTrigger(ChatComposerTrigger trigger) {
    widget.controller.value = ChatThreadService.instance.notifier.insertTrigger(
      widget.controller.value,
      trigger.symbol,
    );
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final label = widget.label;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: compact
          ? const EdgeInsets.fromLTRB(13, 10, 10, 6)
          : const EdgeInsets.fromLTRB(16, 12, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.panel,
        border: Border.all(
          color: _focused ? AppColors.brass : AppColors.userBubbleBorder,
        ),
        borderRadius: BorderRadius.circular(compact ? 18 : 22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                if (label != null)
                  Padding(padding: const EdgeInsets.only(top: 3), child: label),
                Expanded(
                  child: ChatReferenceComposerField(
                    controller: widget.controller,
                    scope: widget.scope,
                    onSend: widget.onSend,
                    hintText: widget.hintText,
                    enabled: widget.enabled,
                    suggestionsResolver: widget.suggestionsResolver,
                    focusNode: _focusNode,
                    dense: true,
                    fontSize: compact ? 13 : 14,
                  ),
                ),
              ],
            ),
          ),
          Row(
            spacing: 4,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ComposerToolbarDensity(
                      iconsOnly: constraints.maxWidth < 460,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 4,
                          children: [
                            if (widget.onAttach case final onAttach?)
                              ChatComposerChip(
                                icon: Icons.attach_file,
                                tooltip: AppLocalizations.of(
                                  context,
                                ).chatAttach,
                                onPressed: onAttach,
                              ),
                            for (final trigger in widget.triggers)
                              _TriggerChip(
                                trigger: trigger,
                                onPressed: widget.enabled
                                    ? () => _insertTrigger(trigger)
                                    : null,
                              ),
                            ...widget.tools,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              ...widget.trailing,
            ],
          ),
        ],
      ),
    );
  }
}

/// La ficha de una referencia, con su símbolo y su nombre: «@ agent».
class _TriggerChip extends StatelessWidget {
  const _TriggerChip({required this.trigger, required this.onPressed});

  final ChatComposerTrigger trigger;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = switch (trigger) {
      ChatComposerTrigger.agent => t.chatTriggerAgent,
      ChatComposerTrigger.directory => t.chatTriggerDirectory,
      ChatComposerTrigger.skill => t.chatTriggerSkill,
    };

    return ChatComposerChip(
      label: ComposerToolbarDensity.iconsOnlyOf(context)
          ? trigger.symbol
          : label,
      tooltip: label,
      outlined: true,
      onPressed: onPressed,
    );
  }
}

class ComposerToolbarDensity extends InheritedWidget {
  const ComposerToolbarDensity({
    super.key,
    required this.iconsOnly,
    required super.child,
  });

  final bool iconsOnly;

  static bool iconsOnlyOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ComposerToolbarDensity>()
          ?.iconsOnly ??
      false;

  @override
  bool updateShouldNotify(ComposerToolbarDensity oldWidget) =>
      iconsOnly != oldWidget.iconsOnly;
}

/// Una ficha de la fila de la píldora: 30 de alto, redonda, tinta suave que
/// se aclara al pasar. Con borde cuando es una ficha con texto; sin borde
/// cuando es solo un ícono.
class ChatComposerChip extends StatefulWidget {
  const ChatComposerChip({
    super.key,
    this.icon,
    this.label,
    this.trailing,
    this.tooltip,
    this.outlined = false,
    this.foreground,
    this.onPressed,
  });

  final IconData? icon;
  final String? label;

  /// Lo que va después del texto: el `▾` de un selector, la `×` que quita
  /// el contexto.
  final Widget? trailing;
  final String? tooltip;
  final bool outlined;

  /// Tinta fija, para una ficha encendida (el modo plan).
  final Color? foreground;
  final VoidCallback? onPressed;

  @override
  State<ChatComposerChip> createState() => _ChatComposerChipState();
}

class _ChatComposerChipState extends State<ChatComposerChip> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final hot = _hovering && enabled;
    final color =
        widget.foreground ?? (hot ? AppColors.ink : AppColors.inkSoft);
    final icon = widget.icon;
    final label = widget.label;
    final trailing = widget.trailing;

    final chip = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: 30,
          constraints: const BoxConstraints(minWidth: 30, maxWidth: 160),
          padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 9),
          decoration: BoxDecoration(
            color: hot ? AppColors.raise : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(
              color: widget.outlined ? AppColors.rule : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              if (icon != null) Icon(icon, size: 15, color: color),
              if (label != null)
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                ),
              ?trailing,
            ],
          ),
        ),
      ),
    );

    return switch (widget.tooltip) {
      final String message => Tooltip(message: message, child: chip),
      null => chip,
    };
  }
}

/// El envío redondo de 32: dorado en el compositor que cambia el rumbo del
/// flujo, claro en el que conversa con Keel AI.
class ChatSendButton extends StatelessWidget {
  const ChatSendButton({
    super.key,
    required this.tone,
    required this.onPressed,
    this.tooltip,
    this.queues = false,
  });

  final ChatSendTone tone;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// Hay un turno corriendo: lo escrito queda en cola para después.
  final bool queues;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      ChatSendTone.primary => (AppColors.brass, AppColors.onBrass),
      ChatSendTone.quiet => (AppColors.ink, AppColors.bg),
    };

    return _RoundComposerButton(
      background: background,
      tooltip: tooltip,
      onPressed: onPressed,
      child: Icon(
        queues ? Icons.schedule_send : Icons.arrow_upward,
        size: 16,
        color: foreground,
      ),
    );
  }
}

/// Detener el turno: el mismo círculo, sobre el fondo elevado, con un
/// cuadrado.
class ChatStopButton extends StatelessWidget {
  const ChatStopButton({super.key, required this.onPressed, this.tooltip});

  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return _RoundComposerButton(
      background: AppColors.raise,
      border: AppColors.userBubbleBorder,
      tooltip: tooltip,
      onPressed: onPressed,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(1.5),
        ),
      ),
    );
  }
}

class _RoundComposerButton extends StatelessWidget {
  const _RoundComposerButton({
    required this.background,
    required this.onPressed,
    required this.child,
    this.border,
    this.tooltip,
  });

  final Color background;
  final Color? border;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final borderColor = border;
    final button = Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: Material(
        color: background,
        shape: CircleBorder(
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 32, height: 32, child: Center(child: child)),
        ),
      ),
    );

    return switch (tooltip) {
      final String message => Tooltip(message: message, child: button),
      null => button,
    };
  }
}
