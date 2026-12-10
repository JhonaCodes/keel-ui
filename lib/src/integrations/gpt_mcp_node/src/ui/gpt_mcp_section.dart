part of '../../gpt_mcp_node.dart';

/// Settings section: GPT MCP of this PC or of the server, picked at the
/// top. Both show the same thing: the ChatGPT connection, the chat's access
/// requests, the granted folders, a folder picker and a new folder for GPT.
class GptMcpSection extends StatefulWidget {
  const GptMcpSection({super.key});

  @override
  State<GptMcpSection> createState() => _GptMcpSectionState();
}

class _GptMcpSectionState extends State<GptMcpSection> {
  GptMcpTarget _target = GptMcpTarget.pc;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsPane(
      title: t.settingGptMcp,
      description: t.descriptionGptMcp,
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: t.settingsGptMcpMachine,
              controls: [
                SettingsSegmented<GptMcpTarget>(
                  options: [
                    (GptMcpTarget.pc, t.labelGptMcpThisPc),
                    (GptMcpTarget.server, t.labelGptMcpServer),
                  ],
                  selected: _target,
                  onSelected: (target) => setState(() => _target = target),
                ),
              ],
            ),
          ],
        ),
        switch (_target) {
          GptMcpTarget.pc => const _GptMcpPcPanel(),
          GptMcpTarget.server => const _GptMcpServerPanel(),
        },
      ],
    );
  }
}

class _GptMcpPcPanel extends StatelessWidget {
  const _GptMcpPcPanel();

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<GptMcpNodeViewModel, GptMcpNodeState>(
        viewmodel: GptMcpNodeService.instance.notifier,
        build: (state, viewmodel, keep) => _GptMcpNodePanel(
          state: state,
          actions: viewmodel,
          canPickLocally: true,
          onOpenPanel: (state.status?.panelUrl ?? '').isEmpty
              ? null
              : viewmodel.openPanel,
        ),
      );
}

class _GptMcpServerPanel extends StatelessWidget {
  const _GptMcpServerPanel();

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<GptMcpServerViewModel, GptMcpNodeState>(
        viewmodel: GptMcpServerService.instance.notifier,
        build: (state, viewmodel, keep) => _GptMcpNodePanel(
          state: state,
          actions: viewmodel,
          canPickLocally: false,
        ),
      );
}

/// One node's GPT MCP, whichever machine it runs on.
class _GptMcpNodePanel extends StatelessWidget {
  const _GptMcpNodePanel({
    required this.state,
    required this.actions,
    required this.canPickLocally,
    this.onOpenPanel,
  });

  final GptMcpNodeState state;
  final GptMcpNodeActions actions;

  /// This PC's folders can also be picked with the system dialog.
  final bool canPickLocally;

  /// The web panel: this PC and the server, with the whole folder tree.
  final Future<void> Function()? onOpenPanel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        _GptMcpConnectionCard(
          state: state,
          onToggle: actions.setEnabled,
          onOpenPanel: onOpenPanel,
        ),
        if (state.requests.isNotEmpty)
          SettingsCard(
            title: t.labelGptMcpRequests,
            children: [
              ...state.requests.map(
                (request) => _GptMcpRequestRow(
                  request: request,
                  onDecide: actions.decide,
                ),
              ),
            ],
          ),
        SettingsCard(
          title: t.labelGptMcpFolders,
          children: [
            if (state.grants.isEmpty)
              SettingsCardBody(
                child: CatalogDetailText(t.messageGptMcpNoFolders, soft: true),
              ),
            ...state.grants.map(
              (grant) =>
                  _GptMcpGrantRow(grant: grant, onChange: actions.setGrant),
            ),
            if (canPickLocally)
              SettingsActionBar(
                children: [
                  _GptMcpAddFolderAction(
                    onPicked: (path) =>
                        actions.setGrant(path, GptAccessMode.read),
                  ),
                ],
              ),
          ],
        ),
        _GptMcpFolderBrowser(state: state, actions: actions),
      ],
    );
  }
}

/// Whether ChatGPT reaches this node, its switch, the connector URL and the
/// last error.
class _GptMcpConnectionCard extends StatelessWidget {
  const _GptMcpConnectionCard({
    required this.state,
    required this.onToggle,
    this.onOpenPanel,
  });

  final GptMcpNodeState state;
  final ValueChanged<bool> onToggle;
  final Future<void> Function()? onOpenPanel;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final connection = state.connection;
    return SettingsCard(
      busy: state.busy,
      children: [
        SettingsRow(
          label: t.settingsGptMcpConnection,
          help: connection.toLabel(t),
          helpTone: connection.toHelpTone(),
          controls: [
            Switch(
              value: state.enabled,
              onChanged: connection == GptMcpConnection.notStarted || state.busy
                  ? null
                  : onToggle,
            ),
          ],
        ),
        if (state.chatUrlHint.isNotEmpty)
          SettingsRow(
            label: t.labelGptMcpChatUrl,
            detail: SettingsToken(text: state.chatUrlHint),
            controls: [
              CatalogIconAction(
                icon: Icons.copy,
                tooltip: t.tooltipCopyToClipboard,
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: state.chatUrlHint)),
              ),
            ],
          ),
        if (onOpenPanel case final open?)
          SettingsRow(
            label: t.buttonGptMcpOpenPanel,
            controls: [CatalogTextAction(label: t.buttonOpen, onPressed: open)],
          ),
        if (state.error case final error?)
          SettingsCardBody(child: SettingsWarning(text: error)),
      ],
    );
  }
}

/// none / read / read-write, for a granted folder or a picker row.
class _GptMcpModeButton extends StatelessWidget {
  const _GptMcpModeButton({required this.mode, required this.onChange});

  final GptAccessMode? mode;
  final ValueChanged<GptAccessMode?>? onChange;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsSegmented<GptAccessMode?>(
      options: [
        (null, t.labelGptMcpNone),
        (GptAccessMode.read, t.labelGptMcpRead),
        (GptAccessMode.write, t.labelGptMcpWrite),
      ],
      selected: mode,
      onSelected: onChange,
    );
  }
}

class _GptMcpGrantRow extends StatelessWidget {
  const _GptMcpGrantRow({required this.grant, required this.onChange});

  final GptGrant grant;
  final Future<void> Function(String folder, GptAccessMode? mode) onChange;

  @override
  Widget build(BuildContext context) => SettingsFactRow(
    label: grant.path.toFolderName(),
    value: grant.path,
    isSoft: true,
    actions: [
      _GptMcpModeButton(
        mode: grant.mode,
        onChange: (mode) => onChange(grant.path, mode),
      ),
    ],
  );
}

/// The node's folders under its base: open one to go in, set its access.
class _GptMcpFolderBrowser extends StatelessWidget {
  const _GptMcpFolderBrowser({required this.state, required this.actions});

  final GptMcpNodeState state;
  final GptMcpNodeActions actions;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsCard(
      children: [
        SettingsRow(
          label: t.labelGptMcpBrowseIn(state.browseLocation),
          controls: [
            if (state.browseParent case final parent?)
              CatalogTextAction(
                label: t.buttonGptMcpUp,
                onPressed: state.busy ? null : () => actions.browse(parent),
              ),
          ],
        ),
        if (state.folders.isEmpty)
          SettingsCardBody(
            child: CatalogDetailText(t.messageGptMcpNoSubfolders, soft: true),
          ),
        ...state.folders.map(
          (folder) => _GptMcpFolderRow(
            folder: folder,
            enabled: !state.busy,
            onOpen: () => actions.browse(folder.path),
            onChange: (mode) => actions.setGrant(folder.path, mode),
          ),
        ),
        SettingsCardBody(
          child: _GptMcpNewFolder(onCreate: actions.createFolder),
        ),
      ],
    );
  }
}

class _GptMcpFolderRow extends StatelessWidget {
  const _GptMcpFolderRow({
    required this.folder,
    required this.enabled,
    required this.onOpen,
    required this.onChange,
  });

  final GptFolderNode folder;
  final bool enabled;
  final VoidCallback onOpen;
  final ValueChanged<GptAccessMode?> onChange;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: enabled ? onOpen : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  spacing: 6,
                  children: [
                    const Icon(
                      Icons.folder_outlined,
                      size: 16,
                      color: AppColors.inkSoft,
                    ),
                    Flexible(
                      child: Text(
                        folder.name,
                        overflow: .ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (folder.inheritedMode case final inherited?)
                      CatalogPill(
                        label: inherited.toLabel(t),
                        tone: CatalogTone.brass,
                      ),
                  ],
                ),
              ),
            ),
          ),
          _GptMcpModeButton(
            mode: folder.explicit,
            onChange: enabled ? onChange : null,
          ),
        ],
      ),
    );
  }
}

/// A new folder for GPT inside the folder shown, granted read-write.
class _GptMcpNewFolder extends StatefulWidget {
  const _GptMcpNewFolder({required this.onCreate});

  final Future<void> Function(String folder, GptAccessMode mode) onCreate;

  @override
  State<_GptMcpNewFolder> createState() => _GptMcpNewFolderState();
}

class _GptMcpNewFolderState extends State<_GptMcpNewFolder> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    await widget.onCreate(name, GptAccessMode.write);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: SettingsTextField(
            controller: _controller,
            hint: t.hintGptMcpNewFolder,
            onSubmitted: (_) => _create(),
          ),
        ),
        CatalogTextAction(
          label: t.buttonGptMcpCreateFolder,
          primary: true,
          onPressed: _create,
        ),
      ],
    );
  }
}

class _GptMcpRequestRow extends StatelessWidget {
  const _GptMcpRequestRow({required this.request, required this.onDecide});

  final GptAccessRequest request;
  final Future<void> Function(String requestId, GptAccessDecision decision)
  onDecide;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsRow(
      label: request.path,
      help: request.toSummary(t),
      controls: [
        CatalogTextAction(
          label: t.buttonGptMcpApprove,
          primary: true,
          onPressed: () => onDecide(request.id, GptAccessDecision.approve),
        ),
        CatalogTextAction(
          label: t.buttonReject,
          onPressed: () => onDecide(request.id, GptAccessDecision.deny),
        ),
      ],
    );
  }
}

class _GptMcpAddFolderAction extends StatelessWidget {
  const _GptMcpAddFolderAction({required this.onPicked});

  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogTextAction(
      label: t.buttonGptMcpAddFolder,
      onPressed: () async {
        final path = await getDirectoryPath(
          confirmButtonText: t.buttonGptMcpAddFolder,
        );
        if (path case final picked?) onPicked(picked);
      },
    );
  }
}

extension GptMcpConnectionText on GptMcpConnection {
  String toLabel(AppLocalizations t) => switch (this) {
    GptMcpConnection.notStarted => t.labelGptMcpNotStarted,
    GptMcpConnection.tokenMissing => t.messageGptMcpTokenMissing,
    GptMcpConnection.off => t.labelGptMcpOff,
    GptMcpConnection.connecting => t.labelGptMcpConnecting,
    GptMcpConnection.connected => t.labelGptMcpConnected,
  };

  SettingsHelpTone toHelpTone() => switch (this) {
    GptMcpConnection.tokenMissing => SettingsHelpTone.error,
    GptMcpConnection.notStarted ||
    GptMcpConnection.off ||
    GptMcpConnection.connecting ||
    GptMcpConnection.connected => SettingsHelpTone.soft,
  };
}

extension GptAccessModeText on GptAccessMode {
  String toLabel(AppLocalizations t) => switch (this) {
    GptAccessMode.read => t.labelGptMcpRead,
    GptAccessMode.write => t.labelGptMcpWrite,
  };
}

extension GptAccessRequestText on GptAccessRequest {
  /// `Lectura · para revisar el informe`.
  String toSummary(AppLocalizations t) => '${mode.toLabel(t)} · $reason';
}

extension GptFolderNodeText on GptFolderNode {
  /// The access a folder gets from a granted parent, when it has none of
  /// its own.
  GptAccessMode? get inheritedMode => explicit == null ? effective : null;
}

extension GptMcpNodeStateText on GptMcpNodeState {
  /// The folder the picker shows, or the base before browsing.
  String get browseLocation => browsePath.isEmpty ? base : browsePath;
}

extension GptFolderPathText on String {
  /// `/Users/me/repos/keel` → `keel`.
  String toFolderName() => p.basename(this);
}
