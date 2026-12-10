part of '../../system_vault.dart';

Future<void> openVaultRestorePanel(BuildContext context) {
  return showFormPanel<void>(context, child: const VaultRestorePanel());
}

Future<void> openVaultClonePanel(BuildContext context) {
  return showFormPanel<void>(context, child: const VaultClonePanel());
}

/// Restaurar mirando primero: se lee el zip del vault, se muestra qué trae y
/// qué pisaría, y recién ahí se aplica lo marcado.
class VaultRestorePanel extends StatelessWidget {
  const VaultRestorePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.actionRestoreFromVault),
      body: ReactiveViewModelBuilder<SystemVaultViewModel, SystemVaultState>(
        viewmodel: SystemVaultService.instance.notifier,
        build: (vault, viewmodel, keep) => SettingsPane(
          description: t.backupVaultRestoreIntro(kVaultBackupFileName),
          children: [
            SettingsCard(
              children: [
                SettingsRow(
                  label: t.backupVaultFileLabel,
                  help: kVaultBackupFileName,
                  controls: [
                    CatalogTextAction(
                      label: t.actionReadBackup,
                      onPressed: vault.busy ? null : viewmodel.inspectVault,
                    ),
                  ],
                ),
              ],
            ),
            if (vault.preview case final preview?)
              _VaultPreview(preview: preview, vault: vault),
            BackupOutcome(busy: vault.busy, log: vault.log),
          ],
        ),
      ),
    );
  }
}

/// El camino de una instalación nueva: traer el repo del vault y restaurar
/// desde él, sin haber configurado nada antes.
class VaultClonePanel extends StatefulWidget {
  const VaultClonePanel({super.key});

  @override
  State<VaultClonePanel> createState() => _VaultClonePanelState();
}

class _VaultClonePanelState extends State<VaultClonePanel> {
  final TextEditingController _url = TextEditingController();
  String _destination = '';

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  bool get _isReady => _url.text.trim().isNotEmpty && _destination.isNotEmpty;

  Future<void> _pickDestination(String confirmLabel) async {
    final path = await getDirectoryPath(confirmButtonText: confirmLabel);
    if (path case final chosen?) setState(() => _destination = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.actionCloneVault),
      body: ReactiveViewModelBuilder<SystemVaultViewModel, SystemVaultState>(
        viewmodel: SystemVaultService.instance.notifier,
        build: (vault, viewmodel, keep) => SettingsPane(
          description: t.backupCloneIntro,
          children: [
            SettingsCard(
              children: [
                SettingsFactRow(
                  label: t.backupRepoLabel,
                  content: SettingsTextField(
                    controller: _url,
                    hint: t.backupRepoHint,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SettingsFactRow(
                  label: t.backupDestinationLabel,
                  value: _destination.isEmpty
                      ? t.backupNoFolderChosen
                      : _destination,
                  isSoft: _destination.isEmpty,
                  actions: [
                    CatalogTextAction(
                      label: t.backupChange,
                      onPressed: vault.busy
                          ? null
                          : () => _pickDestination(t.backupUseThisFolder),
                    ),
                  ],
                ),
                SettingsActionBar(
                  alignEnd: true,
                  children: [
                    CatalogTextAction(
                      label: t.actionCloneAndRead,
                      primary: true,
                      onPressed: vault.busy || !_isReady
                          ? null
                          : () => viewmodel.cloneAndInspect(
                              url: _url.text,
                              destination: _destination,
                            ),
                    ),
                  ],
                ),
              ],
            ),
            if (vault.preview case final preview?)
              _VaultPreview(preview: preview, vault: vault),
            BackupOutcome(busy: vault.busy, log: vault.log),
          ],
        ),
      ),
    );
  }
}

/// Qué trae el respaldo leído y qué pisaría, con el botón de aplicar. Es la
/// misma pregunta en los dos caminos —restaurar y clonar—, así que es un
/// solo widget.
class _VaultPreview extends StatelessWidget {
  const _VaultPreview({required this.preview, required this.vault});

  final BackupPreview preview;
  final SystemVaultState vault;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = SystemVaultService.instance.notifier;
    if (preview.isEmpty) {
      return SettingsCard(
        children: [
          SettingsCardBody(child: CatalogDetailText(t.messageBackupEmpty)),
        ],
      );
    }
    return BackupPreviewCard(
      preview: preview,
      marked: vault.selectedSections,
      onMark: viewmodel.markSection,
      onApply: vault.busy ? null : viewmodel.applyMarked,
      notes: [
        if (preview.knowledgeDocCounts.isNotEmpty)
          t.backupVaultKnowledgeDocsNote(preview.toKnowledgeDocsSummary()),
        if (preview.secretCount > 0)
          t.backupVaultSecretsNote(preview.secretCount),
      ],
    );
  }
}
