part of '../../system_vault.dart';

/// La pantalla de Respaldo.
///
/// Existe porque «Respaldo» y «Ajustes» abrían literalmente la misma: los dos
/// botones del rail llamaban `openSettingsPanel(context)` sin argumentos, y
/// `SettingsPanel` no recibe ninguno, así que era imposible que difirieran.
/// Lo de respaldo quedaba enterrado a mitad del scroll de Configuración.
///
/// La página es [VaultBackupPage], la misma que muestra la sección Respaldo
/// de Ajustes: el mismo control en dos lugares distintos es lo que hace
/// dudar cuál es el bueno.
Future<void> openVaultPanel(BuildContext context) {
  return showFormPanel<void>(context, width: 680, child: const VaultPanel());
}

class VaultPanel extends StatelessWidget {
  const VaultPanel({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    appBar: SettingsAppBar(title: AppLocalizations.of(context).pageTitleBackup),
    body: const VaultBackupPage(),
  );
}

/// Todo lo que habla de sobrevivir a una desinstalación, en una sola
/// página: arriba el estado del vault y «Respaldar ahora», abajo restaurar
/// desde cualquiera de los tres orígenes y el respaldo en un archivo.
///
/// Sin carpeta de vault elegida, la tarjeta de arriba es la bienvenida:
/// elegir carpeta o clonar el repo de un vault que ya exista.
class VaultBackupPage extends StatelessWidget {
  const VaultBackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, settingsViewmodel, keepSettings) =>
          ReactiveViewModelBuilder<SystemVaultViewModel, SystemVaultState>(
            viewmodel: SystemVaultService.instance.notifier,
            build: (vault, viewmodel, keep) => SettingsPane(
              children: [
                if (settingsViewmodel.hasVaultFolder)
                  _VaultStatusCard(vault: vault, settings: settings)
                else
                  const _VaultEmptyCard(),
                _VaultRestoreCard(
                  busy: vault.busy,
                  hasFolder: settingsViewmodel.hasVaultFolder,
                ),
                const _BackupFileCard(),
              ],
            ),
          ),
    );
  }
}

/// Cuándo fue el último respaldo, cuánto ocupa, dónde está y qué entra.
class _VaultStatusCard extends StatelessWidget {
  const _VaultStatusCard({required this.vault, required this.settings});

  final SystemVaultState vault;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = SystemVaultService.instance.notifier;
    return SettingsCard(
      busy: vault.busy,
      children: [
        SettingsStatusHeader(
          headline: vault.toHeadline(t, DateTime.now()),
          lines: vault.toStatusLines(t),
          pill: CatalogPill(
            label: vault.toStatusLabel(t),
            tone: vault.toStatusTone(),
          ),
          actions: [
            CatalogTextAction(
              label: t.backupNow,
              primary: true,
              onPressed: vault.busy ? null : viewmodel.backup,
            ),
          ],
        ),
        if (vault.warning case final warning?)
          SettingsCardBody(child: SettingsWarning(text: warning)),
        SettingsFactRow(
          label: t.backupFolderLabel,
          value: settings.vaultPath,
          actions: [_ChooseVaultFolderAction(label: t.backupChange)],
        ),
        SettingsFactRow(
          label: t.backupRepoLabel,
          content: _RepoUrlField(initialValue: settings.vaultRepoUrl),
          actions: [
            if (viewmodel.repoWebUrl case final url?)
              CatalogTextAction(
                label: t.buttonOpen,
                onPressed: () => openExternalUrl(url),
              ),
          ],
        ),
        const _VaultContentsRows(),
        if (vault.log.isNotEmpty)
          SettingsCardBody(child: CatalogCodeBlock(vault.log)),
      ],
    );
  }
}

/// Sin carpeta elegida: dónde va a vivir el vault, o traer uno que ya
/// exista.
class _VaultEmptyCard extends StatelessWidget {
  const _VaultEmptyCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsCard(
      children: [
        SettingsStatusHeader(
          headline: t.backupEmptyTitle,
          lines: [t.backupEmptyBody],
          pill: CatalogPill(
            label: t.backupNotConfigured,
            tone: CatalogTone.red,
          ),
          actions: [
            _ChooseVaultFolderAction(
              label: t.backupChooseFolder,
              primary: true,
            ),
            CatalogTextAction(
              label: t.backupRestoreFromRepo,
              onPressed: () => openVaultClonePanel(context),
            ),
          ],
        ),
        const _VaultContentsRows(),
      ],
    );
  }
}

/// Qué entra en el vault y qué no entra nunca.
class _VaultContentsRows extends StatelessWidget {
  const _VaultContentsRows();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SettingsFactRow(
          label: t.backupWhatGoesInLabel,
          value: t.backupWhatGoesIn,
        ),
        SettingsFactRow(
          label: t.backupWhatNeverGoesLabel,
          value: t.backupWhatNeverGoes,
          isSoft: true,
        ),
      ],
    );
  }
}

/// Los tres orígenes para restaurar, juntos: el vault de esta máquina, un
/// repo que se clona y un archivo.
class _VaultRestoreCard extends StatelessWidget {
  const _VaultRestoreCard({required this.busy, required this.hasFolder});

  final bool busy;
  final bool hasFolder;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsCard(
      title: t.backupRestoreTitle,
      subtitle: t.backupRestoreHelp,
      children: [
        SettingsActionBar(
          children: [
            CatalogTextAction(
              label: t.backupRestoreFromVault,
              onPressed: busy || !hasFolder
                  ? null
                  : () => openVaultRestorePanel(context),
            ),
            CatalogTextAction(
              label: t.backupRestoreFromRepo,
              onPressed: busy ? null : () => openVaultClonePanel(context),
            ),
            CatalogTextAction(
              label: t.backupRestoreFromFile,
              onPressed: () => openBackupImportPanel(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// El respaldo portable en un archivo: aparte, porque es el único camino
/// que puede llevar los valores de los secrets.
class _BackupFileCard extends StatelessWidget {
  const _BackupFileCard();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsCard(
      title: t.backupFileTitle,
      subtitle: t.backupFileHelp,
      children: [
        SettingsActionBar(
          children: [
            CatalogTextAction(
              label: t.buttonExport,
              onPressed: () => openBackupExportPanel(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// La carpeta del vault se elige con el selector del sistema, nunca se
/// escribe a mano. Una ruta tipeada con un dedo de más es un respaldo que
/// se escribe en el lugar equivocado y parece haber funcionado.
class _ChooseVaultFolderAction extends StatelessWidget {
  const _ChooseVaultFolderAction({required this.label, this.primary = false});

  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogTextAction(
      label: label,
      primary: primary,
      onPressed: () async {
        final chosen = await getDirectoryPath(
          confirmButtonText: t.backupUseThisFolder,
        );
        if (chosen case final path?) {
          await SystemVaultService.instance.notifier.useFolder(path);
        }
      },
    );
  }
}

/// La URL del repo del vault, que se guarda al confirmar o al salir del
/// campo: el valor vuelve siempre al ViewModel, no vive solo en el widget.
class _RepoUrlField extends StatefulWidget {
  const _RepoUrlField({required this.initialValue});

  final String initialValue;

  @override
  State<_RepoUrlField> createState() => _RepoUrlFieldState();
}

class _RepoUrlFieldState extends State<_RepoUrlField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save(String url) =>
      SettingsService.instance.notifier.setVaultRepoUrl(url);

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        if (!hasFocus) _save(_controller.text);
      },
      child: SettingsTextField(
        controller: _controller,
        hint: AppLocalizations.of(context).backupRepoHint,
        onSubmitted: _save,
      ),
    );
  }
}

extension VaultBackupAgeText on DateTime {
  /// `hace 2 días`, `hace 5 min`, `recién`.
  String toBackupAge(AppLocalizations t, DateTime now) {
    final elapsed = now.difference(this);
    return switch (elapsed) {
      Duration(inMinutes: < 1) => t.backupAgeNow,
      Duration(inHours: < 1) => t.backupAgeMinutes(elapsed.inMinutes),
      Duration(inDays: < 1) => t.backupAgeHours(elapsed.inHours),
      _ => t.backupAgeDays(elapsed.inDays),
    };
  }
}

extension VaultSizeText on int {
  /// KiB → `14.2 MB`.
  String toMegabytes() => '${(this / 1024).toStringAsFixed(1)} MB';
}

extension SystemVaultStateText on SystemVaultState {
  /// `Último respaldo hace 2 días`, o que todavía no hay ninguno.
  String toHeadline(AppLocalizations t, DateTime now) => switch (lastBackupAt) {
    final at? => t.backupLastAt(at.toBackupAge(t, now)),
    null => t.backupNoneYet,
  };

  /// Las líneas bajo el encabezado: cuánto ocupa y dónde está, y qué corre
  /// solo.
  List<String> toStatusLines(AppLocalizations t) => [
    if (lastBackupAt != null)
      [
        if (gitSizeKiB > 0) t.backupRepoSize(gitSizeKiB.toMegabytes()),
        _whereLabel(t),
      ].join(' · '),
    t.backupAutoNote,
  ];

  String _whereLabel(AppLocalizations t) =>
      switch ((isRepo && hasRemote, hasUnpushedBackup)) {
        (false, _) => t.backupWhereLocal,
        (true, true) => t.backupWhereUnpushed,
        (true, false) => t.backupWhereRemote,
      };

  String toStatusLabel(AppLocalizations t) => switch ((busy, needsAttention)) {
    (true, _) => t.backupBusy,
    (false, true) => t.backupNeedsAttention,
    (false, false) => t.backupUpToDate,
  };

  CatalogTone toStatusTone() => switch ((busy, needsAttention)) {
    (true, _) => CatalogTone.brass,
    (false, true) => CatalogTone.red,
    (false, false) => CatalogTone.green,
  };
}
