import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/chat_thread_viewmodel.dart';

/// El turno en vivo, en una línea: tres puntos dorados y «Thinking… 4 s ·
/// reading the session log».
///
/// Los segundos los lleva [ChatThreadViewModel]: la línea arranca el
/// cronómetro de su turno al aparecer y lo suelta al irse, y solo dibuja el
/// número que el ViewModel le da.
class ChatLiveLine extends StatefulWidget {
  const ChatLiveLine({
    super.key,
    required this.clockKey,
    required this.status,
    this.detail,
    this.fontScale = 1,
  });

  /// De qué turno es el cronómetro: el agente en un chat 1:1; sesión y
  /// miembro en un hilo compartido.
  final String clockKey;

  /// La fase, ya traducida: «Thinking…», «writing…».
  final String status;

  /// Lo que está haciendo ahora mismo, si hay una herramienta corriendo.
  final String? detail;
  final double fontScale;

  @override
  State<ChatLiveLine> createState() => _ChatLiveLineState();
}

class _ChatLiveLineState extends State<ChatLiveLine> {
  ChatThreadViewModel get _viewmodel => ChatThreadService.instance.notifier;

  @override
  void initState() {
    super.initState();
    _viewmodel.startClock(widget.clockKey);
  }

  @override
  void didUpdateWidget(ChatLiveLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clockKey == widget.clockKey) return;
    _viewmodel
      ..stopClock(oldWidget.clockKey)
      ..startClock(widget.clockKey);
  }

  @override
  void dispose() {
    _viewmodel.stopClock(widget.clockKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return ReactiveViewModelBuilder<ChatThreadViewModel, ChatLiveClockState>(
      viewmodel: _viewmodel,
      build: (clock, viewmodel, keep) {
        final elapsed = t.chatLiveElapsed(
          widget.status,
          clock.secondsOf(widget.clockKey),
        );
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const ChatLiveDots(),
            Flexible(
              child: Text(
                switch (widget.detail) {
                  final String detail => t.chatLiveDetail(elapsed, detail),
                  null => elapsed,
                },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5 * widget.fontScale,
                  color: AppColors.inkSoft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tres puntos dorados de 5 px que titilan en cadena (1,2 s, desfasados
/// 0,2 s). Con las animaciones del sistema apagadas quedan quietos.
class ChatLiveDots extends StatefulWidget {
  const ChatLiveDots({super.key});

  @override
  State<ChatLiveDots> createState() => _ChatLiveDotsState();
}

class _ChatLiveDotsState extends State<ChatLiveDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          for (final delay in const [0.0, 0.2, 0.4])
            _LiveDot(
              opacity: still
                  ? 1
                  : _LiveDot.opacityAt(_controller.value - delay / 1.2),
            ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.opacity});

  final double opacity;

  /// La curva del titileo: tenue hasta el 0 %, plena al 40 %, tenue de nuevo
  /// al 80 % y así hasta el final del ciclo.
  static double opacityAt(double phase) {
    final at = phase - phase.floorToDouble();
    if (at < 0.4) return 0.25 + 0.75 * (at / 0.4);
    if (at < 0.8) return 1 - 0.75 * ((at - 0.4) / 0.4);
    return 0.25;
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: 5,
        height: 5,
        decoration: const BoxDecoration(
          color: AppColors.brass,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
