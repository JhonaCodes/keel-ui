part of '../../catalog_backup.dart';

/// «Qué trae y qué pisa»: una fila por sección con su casilla, cuánto trae
/// y —en rojo— lo tuyo que reemplaza; una sola advertencia y un solo botón
/// para aplicar. Es la misma pregunta venga el respaldo del vault, de un
/// repo clonado o de un archivo, así que es una sola tarjeta.
class BackupPreviewCard extends StatelessWidget {
  const BackupPreviewCard({
    super.key,
    required this.preview,
    required this.marked,
    required this.onMark,
    required this.onApply,
    this.notes = const [],
    this.extraRows = const [],
  });

  final BackupPreview preview;
  final Set<BackupSection> marked;
  final void Function(BackupSection section, bool marked) onMark;

  /// Null mientras no hay nada que aplicar o algo está corriendo.
  final VoidCallback? onApply;

  /// Lo que viaja aparte de las secciones: documentos de saber, secrets.
  final List<String> notes;

  /// Filas con casilla que no son secciones (los secrets de un archivo).
  final List<Widget> extraRows;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsCard(
      title: t.backupPreviewTitle,
      children: [
        SettingsCardBody(
          padding: const EdgeInsets.fromLTRB(10, 8, 14, 14),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 10,
            children: [
              Column(
                crossAxisAlignment: .stretch,
                spacing: 2,
                children: [
                  ...preview.sectionsPresent.map(
                    (section) => BackupPreviewRow(
                      label: section.toLabel(t),
                      meta: preview.toSectionLine(section, t),
                      overwrites: preview.overwritesIn(section).isNotEmpty,
                      marked: marked.contains(section),
                      onChanged: (checked) => onMark(section, checked),
                    ),
                  ),
                  ...extraRows,
                ],
              ),
              ...notes.map((note) => CatalogDetailText(note, soft: true)),
              SettingsWarning(text: t.backupOverwriteWarning),
              Wrap(
                alignment: .end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  CatalogTextAction(
                    label: t.buttonCancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  CatalogTextAction(
                    label: t.backupRestoreMarked,
                    primary: true,
                    onPressed: onApply,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Una fila del preview: casilla, nombre, cuánto trae y qué pisa. En rojo
/// cuando lo marcado reemplaza algo de esta máquina; desmarcada dice que no
/// se trae.
class BackupPreviewRow extends StatelessWidget {
  const BackupPreviewRow({
    super.key,
    required this.label,
    required this.meta,
    required this.marked,
    required this.onChanged,
    this.overwrites = false,
  });

  final String label;
  final String meta;
  final bool marked;
  final ValueChanged<bool> onChanged;
  final bool overwrites;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      hoverColor: AppColors.panel,
      onTap: () => onChanged(!marked),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          spacing: 8,
          children: [
            SizedBox.square(
              dimension: 18,
              child: Checkbox(
                value: marked,
                visualDensity: .compact,
                materialTapTargetSize: .shrinkWrap,
                side: const BorderSide(color: AppColors.userBubbleBorder),
                onChanged: (checked) => onChanged(checked ?? false),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: .w500,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    meta,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: overwrites && marked
                          ? AppColors.errInk
                          : AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            if (!marked)
              Text(
                t.backupNotBrought,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.inkFaint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// El progreso y el resultado de la última operación, abajo de la página.
class BackupOutcome extends StatelessWidget {
  const BackupOutcome({super.key, required this.busy, required this.log});

  final bool busy;
  final String log;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 10,
    children: [
      if (busy) const LinearProgressIndicator(minHeight: 1.5),
      if (log.isNotEmpty) CatalogCodeBlock(log),
    ],
  );
}

extension BackupSectionText on BackupSection {
  String toLabel(AppLocalizations t) => switch (this) {
    BackupSection.skills => t.labelSkills,
    BackupSection.rules => t.labelRules,
    BackupSection.hooks => t.labelHooks,
    BackupSection.tools => t.backupSectionTools,
    BackupSection.workflows => t.labelWorkflows,
    BackupSection.mcpServers => t.navMcpIntegrations,
    BackupSection.knowledgeBases => t.labelKnowledgeBases,
    BackupSection.agents => t.labelAgents,
    BackupSection.projects => t.pageTitleProjects,
    BackupSection.requirements => t.backupSectionRequirements,
    BackupSection.boards => t.sidebarSectionBoards,
    BackupSection.layaForms => t.backupSectionLayaForms,
    BackupSection.locks => t.backupSectionLocks,
  };
}

extension BackupPreviewText on BackupPreview {
  /// Los nombres de [section] que ya existen acá y el respaldo reemplaza.
  List<String> overwritesIn(BackupSection section) =>
      conflicts[section] ?? const [];

  int countIn(BackupSection section) => names[section]?.length ?? 0;

  /// `142 · 3 pisan las tuyas: a, b, c`, o `24 · nada se pisa`.
  String toSectionLine(BackupSection section, AppLocalizations t) {
    final overwritten = overwritesIn(section);
    return overwritten.isEmpty
        ? t.backupSectionNothingOverwritten(countIn(section))
        : t.backupSectionOverwrites(
            countIn(section),
            overwritten.length,
            overwritten.join(', '),
          );
  }

  /// `saber (12), recetas (3)`.
  String toKnowledgeDocsSummary() => knowledgeDocCounts.entries
      .map((entry) => '${entry.key} (${entry.value})')
      .join(', ');
}
