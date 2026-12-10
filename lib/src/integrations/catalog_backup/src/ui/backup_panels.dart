part of '../../catalog_backup.dart';

Future<void> openBackupExportPanel(BuildContext context) {
  return showFormPanel<void>(context, child: const BackupExportPanel());
}

Future<void> openBackupImportPanel(BuildContext context) {
  return showFormPanel<void>(context, child: const BackupImportPanel());
}

/// Elegir qué secciones viajan y a dónde. Los secrets son un opt-in aparte,
/// con su advertencia — "todo" nunca los incluye solo.
class BackupExportPanel extends StatelessWidget {
  const BackupExportPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.actionExportBackup),
      body:
          ReactiveViewModelBuilder<CatalogBackupViewModel, CatalogBackupState>(
            viewmodel: CatalogBackupService.instance.notifier,
            build: (backup, viewmodel, keep) => SettingsPane(
              description: t.backupExportIntro,
              children: [
                SettingsCard(
                  title: t.backupExportWhat,
                  children: [
                    SettingsCardBody(
                      child: SettingsCheckGrid(
                        children: [
                          ...BackupSection.values.map(
                            (section) => SettingsCheck(
                              label: section.toLabel(t),
                              value: backup.isExportMarked(section),
                              onChanged: (marked) =>
                                  viewmodel.markExportSection(section, marked),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SettingsCard(
                  children: [
                    SettingsRow(
                      label: t.actionIncludeSecrets,
                      help: t.backupExportSecretsHelp,
                      helpTone: SettingsHelpTone.error,
                      controls: [
                        Switch(
                          value: backup.exportsSecrets,
                          onChanged: viewmodel.setExportsSecrets,
                        ),
                      ],
                    ),
                  ],
                ),
                Align(
                  alignment: .centerRight,
                  child: CatalogTextAction(
                    label: t.actionChooseDestinationAndExport,
                    primary: true,
                    onPressed: backup.canExport ? viewmodel.exportMarked : null,
                  ),
                ),
                BackupOutcome(busy: backup.busy, log: backup.log),
              ],
            ),
          ),
    );
  }
}

/// Importar mirando primero: se elige el archivo, se muestra qué trae y qué
/// pisaría, y recién ahí se aplica lo marcado.
class BackupImportPanel extends StatelessWidget {
  const BackupImportPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.pageTitleImportBackup),
      body:
          ReactiveViewModelBuilder<CatalogBackupViewModel, CatalogBackupState>(
            viewmodel: CatalogBackupService.instance.notifier,
            build: (backup, viewmodel, keep) => SettingsPane(
              description: t.backupImportIntro,
              children: [
                SettingsCard(
                  children: [
                    SettingsRow(
                      label: t.backupFileLabel,
                      help: backup.loadedFileName ?? t.backupNoFileChosen,
                      controls: [
                        CatalogTextAction(
                          label: t.backupChooseFile,
                          onPressed: backup.busy
                              ? null
                              : viewmodel.pickAndInspect,
                        ),
                      ],
                    ),
                  ],
                ),
                if (backup.preview case final preview?)
                  _BackupImportPreview(preview: preview, backup: backup),
                BackupOutcome(busy: backup.busy, log: backup.log),
              ],
            ),
          ),
    );
  }
}

/// Qué trae el archivo cargado: las secciones y, aparte, sus secrets.
class _BackupImportPreview extends StatelessWidget {
  const _BackupImportPreview({required this.preview, required this.backup});

  final BackupPreview preview;
  final CatalogBackupState backup;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = CatalogBackupService.instance.notifier;
    if (preview.isEmpty) {
      return SettingsCard(
        children: [
          SettingsCardBody(
            child: CatalogDetailText(t.messageErrorFileContainsNothing),
          ),
        ],
      );
    }
    return BackupPreviewCard(
      preview: preview,
      marked: backup.importSections,
      onMark: viewmodel.markImportSection,
      onApply: backup.canApplyImport ? viewmodel.applyMarked : null,
      notes: [
        if (preview.knowledgeDocCounts.isNotEmpty)
          t.backupFileKnowledgeDocsNote(preview.toKnowledgeDocsSummary()),
      ],
      extraRows: [
        if (preview.secretCount > 0)
          BackupPreviewRow(
            label: t.labelSecrets,
            meta: t.backupFileSecretsLine(
              preview.secretCount,
              preview.secretsWithValue,
            ),
            marked: backup.importsSecrets,
            onChanged: viewmodel.setImportsSecrets,
          ),
      ],
    );
  }
}
