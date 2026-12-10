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
            ],
          ),
        ],
      ),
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
