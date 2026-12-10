part of '../../system_vault.dart';

/// Decide qué se ve al abrir la app: la bienvenida del vault o el sistema.
///
/// La bienvenida aparece SOLO cuando no hay nada que perder —cero skills,
/// cero agentes, cero proyectos— y el usuario no la contestó antes. Es el
/// caso exacto de "reinstalé y quiero todo de vuelta": con el sistema
/// poblado, restaurar vuelve a ser una decisión con preview.
class VaultBootGate extends StatefulWidget {
  final Widget child;

  const VaultBootGate({super.key, required this.child});

  @override
  State<VaultBootGate> createState() => _VaultBootGateState();
}

class _VaultBootGateState extends State<VaultBootGate> {
  late Future<bool> _shouldWelcome = _decide();

  Future<bool> _decide() async {
    // La bandera sale de los ajustes, que es UNA clave. Con ella puesta —el
    // caso de siempre— esto contesta al instante y la app se ve enseguida,
    // cargando por detrás con la barra de arriba prendida.
    //
    // Antes acá se esperaban los once catálogos, y eso reemplazaba la
    // pantalla entera por un spinner durante todo el arranque.
    await SettingsService.instance.notifier.ready;
    if (SettingsService.instance.notifier.data.vaultOnboardingDone) {
      return false;
    }

    // Recién si nunca se hizo la bienvenida hace falta saber si hay algo
    // guardado, y para eso sí hay que esperar a que los catálogos carguen:
    // preguntar antes daría "vacío" siempre, y la bienvenida se le
    // aparecería a alguien que tiene todo.
    await awaitCatalogsReady();
    return catalogIsEmpty();
  }

  void _finish() {
    SettingsService.instance.notifier.markVaultOnboardingDone();
    setState(() => _shouldWelcome = Future.value(false));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _shouldWelcome,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (snapshot.data != true) return widget.child;
        return VaultWelcomeScreen(onFinish: _finish);
      },
    );
  }
}

/// "Este sistema está vacío: ¿lo traigo de tu repo o empiezas de cero?".
class VaultWelcomeScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const VaultWelcomeScreen({super.key, required this.onFinish});

  @override
  State<VaultWelcomeScreen> createState() => _VaultWelcomeScreenState();
}

class _VaultWelcomeScreenState extends State<VaultWelcomeScreen> {
  final TextEditingController _url = TextEditingController();
  String _destination = '';
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    _url.text = SettingsService.instance.notifier.data.vaultRepoUrl;
    _destination = SettingsService.instance.notifier.data.vaultPath;
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _pickDestination(String confirmLabel) async {
    final path = await getDirectoryPath(confirmButtonText: confirmLabel);
    if (path case final chosen?) setState(() => _destination = chosen);
  }

  Future<void> _bringEverything() async {
    await SystemVaultService.instance.notifier.bootstrapFrom(
      url: _url.text,
      destination: _destination,
    );
    if (!mounted) return;
    // Si el respaldo entró, el sistema ya no está vacío: se entra a la app.
    // Si falló, el error queda a la vista y la pantalla no se va.
    if (catalogIsEmpty()) return;
    setState(() => _restored = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child:
              ReactiveViewModelBuilder<SystemVaultViewModel, SystemVaultState>(
                viewmodel: SystemVaultService.instance.notifier,
                build: (vault, viewmodel, keep) => SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: 16,
                    children: [
                      SettingsPaneTitle(
                        title: t.backupWelcomeTitle,
                        description: t.backupWelcomeBody,
                      ),
                      SettingsCard(
                        busy: vault.busy,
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
                            label: t.backupFolderLabel,
                            value: _destination.isEmpty
                                ? t.backupNoFolderChosen
                                : _destination,
                            isSoft: _destination.isEmpty,
                            actions: [
                              CatalogTextAction(
                                label: t.backupChange,
                                onPressed: vault.busy
                                    ? null
                                    : () => _pickDestination(
                                        t.backupUseThisFolder,
                                      ),
                              ),
                            ],
                          ),
                          SettingsCardBody(
                            child: CatalogDetailText(
                              t.backupWelcomeAdoptNote(kVaultBackupFileName),
                              soft: true,
                            ),
                          ),
                          _WelcomeActions(
                            busy: vault.busy,
                            restored: _restored,
                            canBring: _destination.isNotEmpty,
                            onBring: _bringEverything,
                            onSkip: widget.onFinish,
                            onEnter: widget.onFinish,
                          ),
                        ],
                      ),
                      BackupOutcome(busy: vault.busy, log: vault.log),
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

class _WelcomeActions extends StatelessWidget {
  final bool busy;
  final bool restored;
  final bool canBring;
  final VoidCallback onBring;
  final VoidCallback onSkip;
  final VoidCallback onEnter;

  const _WelcomeActions({
    required this.busy,
    required this.restored,
    required this.canBring,
    required this.onBring,
    required this.onSkip,
    required this.onEnter,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsActionBar(
      alignEnd: true,
      children: switch (restored) {
        true => [
          CatalogTextAction(
            label: t.backupWelcomeEnter,
            primary: true,
            onPressed: onEnter,
          ),
        ],
        false => [
          CatalogTextAction(
            label: t.backupWelcomeSkip,
            onPressed: busy ? null : onSkip,
          ),
          CatalogTextAction(
            label: t.backupWelcomeBring,
            primary: true,
            onPressed: busy || !canBring ? null : onBring,
          ),
        ],
      },
    );
  }
}
