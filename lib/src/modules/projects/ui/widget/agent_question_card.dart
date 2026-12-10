import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/core/ui/pending_request_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/shared/num_extension.dart';

/// An agent asking the owner something, in THAT agent's color: its badge
/// large on the left, «@agente te pregunta» with when, the question cut to
/// three lines with «Ver completo», the options as buttons and, on the
/// right, the answer field with «Responder».
///
/// The same card above the composer (with [answer]) and in the thread
/// (without it: what was asked). Its height stays bounded: a long question
/// is read whole in the side panel, which carries the same controls.
class AgentQuestionCard extends StatefulWidget {
  const AgentQuestionCard({
    super.key,
    required this.askerName,
    required this.body,
    required this.meta,
    this.asker,
    this.options = const [],
    this.answer,
    this.onOption,
    this.isAnswered = false,
  });

  /// The member who asks; null when the handle matches nobody.
  final ThreadAgentBadge? asker;
  final String askerName;
  final String body;

  /// «16:19», or «hace 2 min · el paso espera tu respuesta».
  final String meta;

  /// The answers the agent offered; a click answers with one.
  final List<String> options;
  final ValueChanged<String>? onOption;

  /// The answer field and its button; null in the thread.
  final Widget? answer;

  /// Already answered: closes the «Ver completo» panel if open.
  final bool isAnswered;

  @override
  State<AgentQuestionCard> createState() => _AgentQuestionCardState();
}

class _AgentQuestionCardState extends State<AgentQuestionCard> {
  NavigatorState? _openPanel;

  Color get _accent => widget.asker?.color ?? AppColors.brass;

  Future<void> _showFull() async {
    final t = AppLocalizations.of(context);
    _openPanel = Navigator.of(context, rootNavigator: true);
    await showFormPanel<void>(
      context,
      child: PendingRequestPanel(
        title: '@${widget.askerName} ${t.agentQuestionAsks}',
        body: widget.body,
        isVerbatim: false,
        actions: _QuestionControls(
          accent: _accent,
          options: widget.options,
          onOption: widget.onOption,
          isAnswered: widget.isAnswered,
          answer: widget.answer,
        ),
      ),
    );
    _openPanel = null;
  }

  void _closePanel() {
    final navigator = _openPanel;
    _openPanel = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator?.mounted ?? false) navigator?.pop();
    });
  }

  @override
  void didUpdateWidget(AgentQuestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnswered && !oldWidget.isAnswered) _closePanel();
  }

  @override
  void dispose() {
    _closePanel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: ShapeDecoration(
      gradient: _accent.toQuestionWash(),
      shape: 12.smoothBorder(side: BorderSide(color: _accent.toQuestionEdge())),
    ),
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(17, 12, 14, 12),
          child: Row(
            crossAxisAlignment: .start,
            spacing: 14,
            children: [
              _AskerGlyph(asker: widget.asker, accent: _accent),
              // El pedido a todo el ancho y la respuesta debajo: a la derecha
              // le quitaba lugar al texto y el campo quedaba de dos renglones.
              Expanded(
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: 10,
                  children: [
                    _QuestionBody(
                      askerName: widget.askerName,
                      accent: _accent,
                      meta: widget.meta,
                      body: widget.body,
                      options: widget.options,
                      onOption: widget.onOption,
                      isAnswered: widget.isAnswered,
                      onShowFull: _showFull,
                    ),
                    ?widget.answer,
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 3,
          child: ColoredBox(color: _accent),
        ),
      ],
    ),
  );
}

/// The asker's badge, large enough to read its initials; a «?» outline
/// when the asker is unknown.
class _AskerGlyph extends StatelessWidget {
  const _AskerGlyph({required this.asker, required this.accent});

  final ThreadAgentBadge? asker;
  final Color accent;

  @override
  Widget build(BuildContext context) => switch (asker) {
    final badge? => AgentBadge(badge: badge, size: 30),
    null => Icon(Icons.help_outline_rounded, size: 28, color: accent),
  };
}

class _QuestionBody extends StatelessWidget {
  const _QuestionBody({
    required this.askerName,
    required this.accent,
    required this.meta,
    required this.body,
    required this.options,
    required this.onOption,
    required this.isAnswered,
    required this.onShowFull,
  });

  final String askerName;
  final Color accent;
  final String meta;
  final String body;
  final List<String> options;
  final ValueChanged<String>? onOption;
  final bool isAnswered;
  final VoidCallback onShowFull;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    mainAxisSize: .min,
    spacing: 4,
    children: [
      _QuestionTitle(askerName: askerName, accent: accent, meta: meta),
      PendingRequestBody(body: body, maxLines: 3, onShowFull: onShowFull),
      if (options.isNotEmpty && onOption != null)
        _QuestionOptions(
          accent: accent,
          options: options,
          onOption: onOption,
          isAnswered: isAnswered,
        ),
    ],
  );
}

/// «@maestro-builder te pregunta ⓘ · 16:19»: the name in its color, the
/// rest soft, on one line.
class _QuestionTitle extends StatelessWidget {
  const _QuestionTitle({
    required this.askerName,
    required this.accent,
    required this.meta,
  });

  final String askerName;
  final Color accent;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '@$askerName',
            style: TextStyle(color: accent, fontWeight: .w600),
          ),
          TextSpan(text: ' ${t.agentQuestionAsks} '),
          const WidgetSpan(
            alignment: .middle,
            child: Icon(
              Icons.help_outline_rounded,
              size: 14,
              color: AppColors.inkSoft,
            ),
          ),
          if (meta.isNotEmpty)
            TextSpan(
              text: '  ·  $meta',
              style: const TextStyle(color: AppColors.inkFaint),
            ),
        ],
      ),
      maxLines: 1,
      overflow: .ellipsis,
      style: const TextStyle(
        fontSize: 12,
        color: AppColors.inkSoft,
        fontWeight: AppWeights.secondary,
      ),
    );
  }
}

/// The offered answers on one scrolling line, so the card keeps its height.
class _QuestionOptions extends StatelessWidget {
  const _QuestionOptions({
    required this.accent,
    required this.options,
    required this.onOption,
    required this.isAnswered,
  });

  final Color accent;
  final List<String> options;
  final ValueChanged<String>? onOption;
  final bool isAnswered;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: .horizontal,
    child: Row(
      spacing: 8,
      children: [
        for (final option in options)
          _OptionButton(
            label: option,
            accent: accent,
            onPressed: switch ((isAnswered, onOption)) {
              (false, final answer?) => () => answer(option),
              _ => null,
            },
          ),
      ],
    ),
  );
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final Color accent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.ink,
      side: BorderSide(color: accent.toOptionEdge()),
      shape: AppRadius.control.smoothBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      minimumSize: Size.zero,
      tapTargetSize: .shrinkWrap,
      textStyle: const TextStyle(fontSize: 11.5, fontFamily: AppFonts.mono),
    ),
    child: Text(label, maxLines: 1),
  );
}

/// The controls in the side panel: the options and the answer field.
class _QuestionControls extends StatelessWidget {
  const _QuestionControls({
    required this.accent,
    required this.options,
    required this.onOption,
    required this.isAnswered,
    required this.answer,
  });

  final Color accent;
  final List<String> options;
  final ValueChanged<String>? onOption;
  final bool isAnswered;
  final Widget? answer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    mainAxisSize: .min,
    spacing: 8,
    children: [
      if (options.isNotEmpty && onOption != null)
        _QuestionOptions(
          accent: accent,
          options: options,
          onOption: onOption,
          isAnswered: isAnswered,
        ),
      ?answer,
    ],
  );
}

/// The compact answer field with «Responder», filled in the agent's color.
class AgentAnswerField extends StatelessWidget {
  const AgentAnswerField({
    super.key,
    required this.accent,
    required this.controller,
    required this.isAnswered,
    required this.onSubmit,
  });

  final Color accent;
  final TextEditingController controller;
  final bool isAnswered;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // En fila: el campo y «Responder» a la misma altura. En columna el
    // botón quedaba aplastado debajo del campo.
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !isAnswered,
            maxLines: 1,
            style: const TextStyle(fontSize: 12, color: AppColors.ink),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppColors.bg,
              hintText: t.agentQuestionAnswerHint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
                borderSide: const BorderSide(color: AppColors.userBubbleBorder),
              ),
            ),
            onSubmitted: onSubmit,
          ),
        ),
        FilledButton(
          onPressed: isAnswered ? null : () => onSubmit(controller.text),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: AppColors.void_,
            shape: AppRadius.control.smoothBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            minimumSize: const Size(0, 38),
            tapTargetSize: .shrinkWrap,
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontFamily: AppFonts.mono,
              fontWeight: .w700,
            ),
          ),
          child: Text(t.sessionDecisionAnswerSubmit, maxLines: 1),
        ),
      ],
    );
  }
}

/// The question card's tones, all from the asker's member color.
extension AgentQuestionTones on Color {
  LinearGradient toQuestionWash() => LinearGradient(
    colors: [withValues(alpha: 0.10), withValues(alpha: 0.02)],
  );

  Color toQuestionEdge() => withValues(alpha: 0.45);

  Color toOptionEdge() => withValues(alpha: 0.5);
}
