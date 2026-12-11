part of '../../catalog_bridge.dart';

/// La sección de Ajustes con el bloque que hay que pegar en un cliente MCP
/// de escritorio —ChatGPT desktop— para que vea el catálogo de Keel.
///
/// Muestra tres cosas distintas según el estado, y ninguna de las tres es
/// un error silencioso: o el catálogo no está sirviendo, o el worker no se
/// compiló todavía, o está todo listo y hay un bloque para copiar.
class ChatGptCatalogSection extends StatelessWidget {
  const ChatGptCatalogSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<CatalogBridgeViewModel, CatalogBridgeState>(
      viewmodel: CatalogBridgeService.instance.notifier,
      build: (bridge, viewmodel, keep) => SettingsPane(
        title: t.settingChatGptCatalog,
        description: t.descriptionChatGptCatalog,
        children: [
          SettingsCard(
            children: [
              SettingsRow(
                label: t.settingsStatusLabel,
                help: bridge.toStatusHelp(t),
                controls: [
                  if (bridge.isWorkerMissing)
                    CatalogTextAction(
                      label: t.buttonCheckAgain,
                      onPressed: viewmodel.refreshCommand,
                    ),
                  CatalogPill(
                    label: bridge.toStatusLabel(t),
                    tone: bridge.toStatusTone(),
                  ),
                ],
              ),
              if (bridge.isInstallable)
                SettingsCardBody(
                  child: _CatalogConfigBlock(
                    json: bridge.command.toPrettyJson(),
                  ),
                ),
              if (bridge.isInstallable)
                SettingsCardBody(
                  child: _ChatTurnProbePanel(
                    executable: bridge.command.executable,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatTurnProbePanel extends StatefulWidget {
  const _ChatTurnProbePanel({required this.executable});
  final String executable;

  @override
  State<_ChatTurnProbePanel> createState() => _ChatTurnProbePanelState();
}

class _ChatTurnProbePanelState extends State<_ChatTurnProbePanel> {
  ChatGptTurnProbe? _probe;
  final _draft = TextEditingController();
  String? _turn;
  String _phase = 'idle';
  String? _error;
  bool _busy = false;
  StreamSubscription<String>? _events;

  Future<void> _advance() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final probe = _probe;
      if (probe == null) {
        final created = await ChatGptTurnProbe.create();
        if (!mounted) {
          await created.dispose();
          return;
        }
        _probe = created;
        _events = created.changes.listen((phase) {
          if (mounted) setState(() => _phase = phase);
        });
      } else {
        _turn = probe.send(message: _draft.text);
      }
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    _events?.cancel();
    final probe = _probe;
    if (probe != null) unawaited(probe.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final probe = _probe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (probe != null)
          TextField(
            controller: _draft,
            minLines: 1,
            maxLines: 4,
            maxLength: 16000,
            decoration: InputDecoration(labelText: t.chatProbeMessage),
            onChanged: (_) => setState(() {}),
          ),
        TextButton(
          onPressed: _busy || probe?.awaitingReply == true ? null : _advance,
          child: Text(switch ((probe, _draft.text.trim().isEmpty)) {
            (null, _) => t.chatProbePair,
            (_, true) => t.chatProbeSend,
            _ => t.chatProbeSendMessage,
          }),
        ),
        if (probe != null) ...[
          Text(t.chatProbeInstructions),
          _CatalogConfigBlock(
            json: const JsonEncoder.withIndent('  ').convert({
              'mcpServers': {
                'keel-chat-probe': {
                  'command': widget.executable,
                  'args': [
                    '--endpoint',
                    CatalogEndpointFile.pathIn(probe.directory.path),
                  ],
                },
              },
            }),
          ),
          if (_turn != null)
            if (probe.dispatchError case final error?)
              SelectableText(error)
            else if (probe.reply case final reply?)
              SelectableText(reply)
            else
              Text(switch (_phase) {
                'completed' => t.chatProbeCompleted,
                'picked' => t.chatProbePicked,
                'read' =>
                  probe.isMessage ? t.chatProbeMessageRead : t.chatProbeRead,
                'expired' => t.chatProbeExpired,
                _ => t.chatProbePending,
              }),
        ],
        if (_error case final message?) SelectableText(message),
      ],
    );
  }
}

extension CatalogBridgeStatePresentation on CatalogBridgeState {
  /// Se sirve el catálogo, pero falta compilar el worker.
  bool get isWorkerMissing => isServing && !command.isResolved;

  String toStatusLabel(AppLocalizations t) =>
      switch ((isServing, command.isResolved)) {
        (false, _) => t.settingsChatGptOff,
        (true, false) => t.settingsBadgeNoWorker,
        (true, true) => t.settingsChatGptReady,
      };

  CatalogTone toStatusTone() => switch ((isServing, command.isResolved)) {
    (false, _) => CatalogTone.faint,
    (true, false) => CatalogTone.red,
    (true, true) => CatalogTone.green,
  };

  String toStatusHelp(AppLocalizations t) =>
      switch ((isServing, command.isResolved)) {
        (false, _) => t.messageCatalogBridgeNotRunning,
        (true, false) => t.messageCatalogWorkerMissing,
        (true, true) => t.settingsChatGptReadyHelp,
      };
}

/// El bloque JSON listo para copiar.
///
/// Es `Stateful` por el acuse: sin él, apretar copiar no cambia nada en
/// pantalla y no hay forma de saber si el clic entró. Mismo molde que
/// `SyntaxHighlightedCodeView` y `CopyMessageReferenceButton` — marca y
/// vuelve sola a los dos segundos.
class _CatalogConfigBlock extends StatefulWidget {
  const _CatalogConfigBlock({required this.json});

  final String json;

  @override
  State<_CatalogConfigBlock> createState() => _CatalogConfigBlockState();
}

class _CatalogConfigBlockState extends State<_CatalogConfigBlock> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.json));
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
    return Column(
      crossAxisAlignment: .start,
      spacing: 8,
      children: [
        CatalogCodeBlock(widget.json),
        CatalogTextAction(
          label: _copied ? t.messageCopiedToClipboard : t.chatCopy,
          onPressed: _copy,
        ),
      ],
    );
  }
}
