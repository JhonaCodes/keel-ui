import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/workspaces/panel.dart';
import 'package:keel_ui/src/modules/workspaces/logic_entry.dart';
import 'package:keel_ui/src/modules/automode/ui/supervisor_screen.dart';
import 'package:keel_ui/src/integrations/app_update/app_update.dart';
import 'package:keel_ui/src/integrations/fault_journal/fault_journal.dart';
import 'package:keel_ui/src/integrations/system_vault/system_vault.dart';
import 'package:keel_core/modules/agents/model/agent.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/agents_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/screen/keel_section_panel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_section_viewmodel.dart';
import 'package:keel_core/modules/projects/model/project.dart';
import 'package:keel_core/modules/requirements/model/internal_requirement.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/projects_viewmodel.dart';
import 'package:keel_ui/src/modules/requirements/viewmodel/requirements_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_panel.dart';
import 'package:keel_ui/src/modules/workspace/model/running_work.dart';
import 'package:keel_ui/src/modules/laya/model/laya_state.dart';
import 'package:keel_ui/src/modules/laya/ui/screen/laya_chat_panel.dart';
import 'package:keel_ui/src/modules/laya/viewmodel/laya_viewmodel.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Ancho de la columna. Sale del texto más largo que tiene que entrar con
/// [_railLabelStyle], no al revés: el rail es lo más angosto que puede ser sin
/// cortar un nombre.
const _railWidth = 72.0;

/// La letra del rail es chica a propósito. Es lo que permite que el nombre
/// entre entero en 72 puntos: con la fuente por defecto haría falta casi el
/// doble de ancho para lo mismo, y el rail se comería el chat.
const _railLabelStyle = TextStyle(
  fontSize: 9,
  height: 1.2,
  fontWeight: FontWeight.w500,
);

/// La columna de la izquierda: los registros de la app. Keel AI vive en la
/// columna de la derecha y el uso de los planes al pie de Proyectos.
///
/// Conversaciones NO — ni los proyectos ni los agentes sueltos. Esa lista
/// vive en el sidebar, y estuvo un tiempo también acá: dos columnas pegadas
/// mostrando los mismos agentes, con dos formas distintas de seleccionarlos.
/// Acá quedó lo que se abre como panel y vuelve a cerrarse.
class AgentRail extends StatefulWidget {
  const AgentRail({
    super.key,
    required this.onOpenProfiles,
    required this.onOpenSkills,
    required this.onOpenRules,
    required this.onOpenHooks,
    required this.onOpenTools,
    required this.onOpenSecrets,
    required this.onOpenMcpServers,
    required this.onOpenKnowledge,
    required this.onOpenWorkflows,
    required this.onOpenRea,
    required this.onOpenBoards,
    required this.onOpenMachine,
  });

  /// Devuelven un `Future` porque el rail necesita saber CUÁNDO se cierra el
  /// panel: mientras está abierto, su botón queda marcado.
  final Future<void> Function() onOpenProfiles;
  final Future<void> Function() onOpenSkills;
  final Future<void> Function() onOpenRules;
  final Future<void> Function() onOpenHooks;
  final Future<void> Function() onOpenTools;
  final Future<void> Function() onOpenSecrets;
  final Future<void> Function() onOpenMcpServers;
  final Future<void> Function() onOpenKnowledge;
  final Future<void> Function() onOpenWorkflows;

  /// La sección «Rea»: las tools de fidelidad, su uso, el flujo y el estado.
  final Future<void> Function() onOpenRea;
  final Future<void> Function() onOpenBoards;
  final Future<void> Function() onOpenMachine;

  @override
  State<AgentRail> createState() => _AgentRailState();
}

class _AgentRailState extends State<AgentRail> {
  /// Qué panel está abierto ahora mismo, si es que alguno.
  ///
  /// El rail NO es una barra de secciones: cada botón abre un panel modal y
  /// lo cierra. Marcarlo para siempre mentiría —diría «estás en Agentes»
  /// mientras mirás un chat—, así que el botón queda marcado solo mientras
  /// su panel está en pantalla.
  String? _openPanel;

  /// El último pedido de abrir la sección Keel que ya se atendió: el aviso
  /// de una aprobación y la notificación de macOS la piden desde fuera del
  /// Navigator, y es acá donde hay uno.
  int _keelRequest = 0;

  @override
  void initState() {
    super.initState();
    final section = KeelSectionService.instance.notifier;
    _keelRequest = section.data.openRequest;
    section.addListener(_onKeelSectionRequest);
  }

  @override
  void dispose() {
    KeelSectionService.instance.notifier.removeListener(_onKeelSectionRequest);
    super.dispose();
  }

  /// Abre la sección Keel cuando alguien lo pide; si ya está abierta, la
  /// sección ya cambió sola a «Aprobaciones». Otro panel abierto se cierra
  /// primero, para no apilar uno sobre otro.
  void _onKeelSectionRequest() {
    final request = KeelSectionService.instance.notifier.data.openRequest;
    if (request == _keelRequest) return;
    _keelRequest = request;
    if (!mounted || _openPanel == 'keel') return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open('keel', () => openKeelSection(context));
    });
  }

  Future<void> _open(String label, Future<void> Function() show) async {
    setState(() => _openPanel = label);
    try {
      await show();
    } finally {
      if (mounted) setState(() => _openPanel = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // `Material` y no `ColoredBox`: el `Material` del `Scaffold` pinta las
    // ondas ANTES que a su hijo, así que una capa opaca del rail las tapaba.
    // El splash y el resaltado del hover se dibujaban y no se veían nunca.
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        width: _railWidth,
        // Alto completo, o el Row de afuera centra la columna entera y los
        // botones flotan en el medio de la ventana en vez de arrancar arriba.
        height: double.infinity,
        child: Column(
          children: [
            // Lo que scrollea cuando la ventana es baja. Ajustes queda fuera,
            // anclado abajo: es lo único que uno busca por su posición y no
            // por su nombre.
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // Laya, solo si la bóveda la tiene: el mini chat para
                    // preguntarle algo cerrado.
                    _LayaRailButton(
                      onPressed: () =>
                          _open('laya', () => openLayaChatPanel(context)),
                      selected: _openPanel == 'laya',
                    ),
                    const SizedBox(height: 12),
                    // Orden por uso real, no por jerarquía del modelo. Arriba lo que
                    // se abre todos los días; abajo lo que se configura una vez y se
                    // deja quieto. El hueco del medio marca el corte entre los dos
                    // grupos sin gastar una línea más.
                    _RailButton(
                      label: t.labelAgents,
                      icon: Icons.badge_outlined,
                      tooltip: t.navRegisteredAgents,
                      onPressed: () => _open('agents', widget.onOpenProfiles),
                      selected: _openPanel == 'agents',
                    ),
                    _RailButton(
                      label: t.labelSkills,
                      icon: Icons.extension_outlined,
                      onPressed: () => _open('skills', widget.onOpenSkills),
                      selected: _openPanel == 'skills',
                    ),
                    _RailButton(
                      label: t.labelWorkflows,
                      icon: Icons.account_tree_outlined,
                      onPressed: () =>
                          _open('workflows', widget.onOpenWorkflows),
                      selected: _openPanel == 'workflows',
                    ),
                    _RailButton(
                      label: 'Logic Explorer',
                      icon: Icons.schema_outlined,
                      tooltip: 'Business Logic Explorer',
                      onPressed: () => _open('logic', () => openLogic(context)),
                      selected: _openPanel == 'logic',
                    ),
                    _RailButton(
                      label: 'Workspaces',
                      icon: Icons.workspaces_outline,
                      tooltip: 'Workspaces',
                      onPressed: () =>
                          _open('workspaces', () => openWorkspaces(context)),
                      selected: _openPanel == 'workspaces',
                    ),
                    _RailButton(
                      label: t.supervisorTitle,
                      icon: Icons.bedtime_outlined,
                      tooltip: t.supervisorTitle,
                      onPressed: () =>
                          _open('supervisor', () => openSupervisor(context)),
                      selected: _openPanel == 'supervisor',
                    ),
                    _RailButton(
                      label: t.labelRea,
                      icon: Icons.fact_check_outlined,
                      onPressed: () => _open('rea', widget.onOpenRea),
                      selected: _openPanel == 'rea',
                    ),
                    _RailButton(
                      label: t.labelRules,
                      icon: Icons.rule_outlined,
                      onPressed: () => _open('rules', widget.onOpenRules),
                      selected: _openPanel == 'rules',
                    ),
                    const SizedBox(height: 12),
                    _RailButton(
                      label: t.labelHooks,
                      icon: Icons.gpp_maybe_outlined,
                      tooltip: t.tooltipGuardrailsAutorun,
                      onPressed: () => _open('hooks', widget.onOpenHooks),
                      selected: _openPanel == 'hooks',
                    ),
                    _RailButton(
                      label: t.labelTools,
                      icon: Icons.terminal_outlined,
                      onPressed: () => _open('tools', widget.onOpenTools),
                      selected: _openPanel == 'tools',
                    ),
                    _RailButton(
                      label: t.pageTitleTestBoard,
                      icon: Icons.tune,
                      tooltip: t.navTestBoards,
                      onPressed: () => _open('boards', widget.onOpenBoards),
                      selected: _openPanel == 'boards',
                    ),
                    _RailButton(
                      label: 'MCP',
                      icon: Icons.hub_outlined,
                      tooltip: t.navMcpIntegrations,
                      onPressed: () => _open('mcp', widget.onOpenMcpServers),
                      selected: _openPanel == 'mcp',
                    ),
                    _RailButton(
                      label: t.navKnowledge,
                      icon: Icons.menu_book_outlined,
                      tooltip: t.navKnowledge,
                      onPressed: () =>
                          _open('knowledge', widget.onOpenKnowledge),
                      selected: _openPanel == 'knowledge',
                    ),
                    _RailButton(
                      label: t.labelSecrets,
                      icon: Icons.key_outlined,
                      onPressed: () => _open('secrets', widget.onOpenSecrets),
                      selected: _openPanel == 'secrets',
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 4),
            // Con Respaldo y Ajustes: son las que hablan de la app y no del
            // trabajo. Fallas arriba de todas ellas porque es la única que
            // se mira porque se prendió, no porque la fuiste a buscar.
            //
            // Solo en debug: en una compilación instalada, un stack de Dart no
            // le dice nada a quien la usa y un punto rojo permanente solo
            // asusta. Ahí las fallas se siguen anotando igual y salen por el
            // canal de reportes, que es donde alguien puede hacer algo con
            // ellas. Ver `reportToDiscord`.
            if (kDebugMode) const _FaultsRailButton(),
            _MachineRailButton(
              onPressed: () => _open('machine', widget.onOpenMachine),
              selected: _openPanel == 'machine',
            ),
            _KeelApiRailButton(
              onPressed: () => _open('keel', () => openKeelSection(context)),
              selected: _openPanel == 'keel',
            ),
            _VaultRailButton(
              onPressed: () => _open('backup', () => openVaultPanel(context)),
              selected: _openPanel == 'backup',
            ),
            _RailButton(
              label: t.navSettings,
              icon: Icons.settings_outlined,
              tooltip: t.labelSettings,
              onPressed: () =>
                  _open('settings', () => openSettingsPanel(context)),
              selected: _openPanel == 'settings',
            ),
            const _InstalledVersionRailButton(),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

/// Versión del bundle abierto y punto de descarga cuando hay una posterior.
///
/// Vive debajo de Ajustes porque describe esta copia de la app, no la máquina
/// ni el proyecto seleccionado.
class _InstalledVersionRailButton extends StatelessWidget {
  const _InstalledVersionRailButton();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<AppUpdateViewModel, AppUpdateState>(
      viewmodel: AppUpdateService.instance.notifier,
      build: (state, viewmodel, keep) {
        final t = AppLocalizations.of(context);
        final release = state.release;
        final available = release.updateAvailable;
        final scheme = Theme.of(context).colorScheme;
        final current = release.current;
        final latest = release.latest;
        final tooltip = available && latest != null
            ? t.updateAvailable(latest.release.buildName)
            : release.error ??
                  (current == null
                      ? t.readingInstalledVersion
                      : t.reviewVersion(current.pubspecValue));

        return Tooltip(
          message: tooltip,
          waitDuration: const Duration(milliseconds: 500),
          child: InkWell(
            onTap: state.checking
                ? null
                : available
                ? viewmodel.downloadLatest
                : () => viewmodel.check(force: true),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
              child: SizedBox(
                width: _railWidth - 12,
                child: Row(
                  children: [
                    if (available) ...[
                      Icon(
                        Icons.download_outlined,
                        size: 9,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 2),
                    ],
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'v${release.displayVersion}',
                          key: const Key('keel-app-version'),
                          maxLines: 1,
                          style: _railLabelStyle.copyWith(
                            fontFamily: AppFonts.mono,
                            color: available ? scheme.primary : scheme.outline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Un registro del rail: icono con su nombre debajo.
///
/// Con tooltip solo, saber a dónde lleva cada uno de los diez iconos obliga
/// a pasar el mouse por todos. El nombre escrito lo resuelve de una mirada;
/// el tooltip queda para el nombre largo cuando [tooltip] difiere del
/// [label] corto que entra en el ancho del rail.
class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.busy = false,
    this.selected = false,
  });

  /// Su panel está abierto ahora mismo.
  final bool selected;

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  /// Que ESTE botón esté haciendo algo. Se dice acá y no atenuando la app:
  /// el aviso vive donde vive la cosa que está trabajando.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = busy || selected
        ? scheme.primary
        : scheme.onSurfaceVariant;

    return Tooltip(
      message: tooltip ?? label,
      waitDuration: const Duration(milliseconds: 600),
      child: InkWell(
        onTap: onPressed,
        // Sin radio la onda sale cuadrada y desbordada; con él queda
        // contenida en el botón, que es lo que se apretó.
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            children: [
              Icon(icon, size: 20, color: foreground),
              // La barrita ocupa el hueco que ya había entre el icono y la
              // etiqueta: aparece y desaparece sin mover un píxel del riel.
              SizedBox(
                height: 3,
                width: 26,
                child: busy
                    ? const LinearProgressIndicator(minHeight: 2)
                    : null,
              ),
              Text(
                label,
                maxLines: label == 'Logic Explorer' ? 2 : 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: _railLabelStyle.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lo que se rompió, con cuántas no miraste.
///
/// Es el único registro del rail que se abre porque se prendió y no porque
/// lo fuiste a buscar: sin el número, una falla de las tres de la mañana se
/// entera el que tenga la consola abierta, o sea nadie.
class _FaultsRailButton extends StatelessWidget {
  const _FaultsRailButton();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<FaultJournalViewModel, FaultJournalState>(
      viewmodel: FaultJournalService.instance.notifier,
      build: (state, viewmodel, keep) {
        final t = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        return Stack(
          alignment: Alignment.topRight,
          children: [
            _RailButton(
              label: t.faultsLabel,
              icon: Icons.report_gmailerrorred_outlined,
              tooltip: switch (state.unseen) {
                0 => t.faultsNone,
                1 => t.faultsOne,
                final count => t.faultsMany(count),
              },
              onPressed: () => openFaultsPanel(context),
            ),
            if (state.unseen > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.error,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    state.unseen > 9 ? '9+' : '${state.unseen}',
                    style: TextStyle(
                      fontFamily: AppFonts.mono,
                      fontSize: 9,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: scheme.onError,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// La máquina, con un punto cuando hay una versión nueva de Keel y la
/// barrita encendida mientras haya algo trabajando.
///
/// El aviso de versión vive acá y no en un cartel aparte porque la respuesta
/// también: la sección Keel de esa pantalla es la que trae los commits y la
/// que reconstruye.
///
/// Lo que corre va en ESTE botón porque es el que lleva a la lista completa
/// de procesos. Y va en la barrita de `busy` y no en un segundo punto: ya hay
/// uno arriba a la derecha para la versión, y dos puntos en la misma esquina
/// son dos avisos que se tapan.
class _MachineRailButton extends StatelessWidget {
  const _MachineRailButton({required this.onPressed, this.selected = false});

  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    // Cuatro escuchas para un botón parece mucho, y es lo que cuesta que la
    // barrita sea VERDAD: si no escuchara a los tres dueños del trabajo, se
    // encendería tarde o se quedaría encendida.
    return ReactiveViewModelBuilder<ProjectsViewModel, ProjectsState>(
      viewmodel: ProjectsService.instance.notifier,
      build: (projectsState, projectsVm, keepProjects) =>
          ReactiveViewModelBuilder<AgentsViewModel, AgentsState>(
            viewmodel: AgentsService.instance.notifier,
            build: (agentsState, agentsVm, keepAgents) =>
                ReactiveViewModelBuilder<
                  RequirementsViewModel,
                  RequirementsState
                >(
                  viewmodel: RequirementsService.instance.notifier,
                  build: (requirementsState, requirements, keepReqs) => _button(
                    context,
                    running: totalRunningWork(
                      projects: projectsState.projects,
                      agents: agentsState.agents,
                      thinkingRequirements: requirementsState.requirements
                          .where(
                            (requirement) =>
                                requirements.isThinking(requirement.id),
                          )
                          .length,
                    ),
                  ),
                ),
          ),
    );
  }

  Widget _button(BuildContext context, {required int running}) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<AppUpdateViewModel, AppUpdateState>(
      viewmodel: AppUpdateService.instance.notifier,
      build: (state, viewmodel, keep) {
        return Stack(
          alignment: Alignment.topRight,
          children: [
            _RailButton(
              label: t.navMachine,
              icon: Icons.memory_outlined,
              busy: running > 0,
              tooltip: switch (running) {
                0 => state.pending ? t.machineUpdateAvailable : t.machineStatus,
                1 => t.machineOneWork,
                _ => t.machineManyWork(running),
              },
              onPressed: onPressed,
              selected: selected,
            ),
            if (state.pending)
              Positioned(
                right: 6,
                top: 4,
                child: _Dot(color: Theme.of(context).colorScheme.primary),
              ),
          ],
        );
      },
    );
  }
}

/// Laya en el riel: aparece cuando la bóveda tiene su URL y su clave.
class _LayaRailButton extends StatelessWidget {
  const _LayaRailButton({required this.onPressed, this.selected = false});

  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<LayaViewModel, LayaState>(
      viewmodel: LayaService.instance.notifier,
      build: (state, viewmodel, keep) => state.configured
          ? _RailButton(
              label: 'Laya',
              icon: Icons.bolt_outlined,
              tooltip: 'Preguntarle a Laya',
              onPressed: onPressed,
              selected: selected,
            )
          : const SizedBox.shrink(),
    );
  }
}

/// El punto de aviso de un registro del rail.
class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// The person's own Keel API: optional, so without a session the button is
/// quiet. Signed in, a dot in the primary colour; a session the server
/// ended, a dot in the error colour — the next click is signing in again.
class _KeelApiRailButton extends StatelessWidget {
  const _KeelApiRailButton({required this.onPressed, this.selected = false});

  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<KeelAccountViewModel, KeelAccountState>(
      viewmodel: KeelAccountService.instance.notifier,
      build: (account, viewmodel, keep) {
        final scheme = Theme.of(context).colorScheme;
        return Stack(
          alignment: Alignment.topRight,
          children: [
            _RailButton(
              label: 'Keel',
              icon: Icons.cloud_outlined,
              busy: account.isSigningIn,
              tooltip: account.railTooltip(AppLocalizations.of(context)),
              onPressed: onPressed,
              selected: selected,
            ),
            switch (account.connection) {
              KeelConnection.off => const SizedBox.shrink(),
              KeelConnection.connected => Positioned(
                right: 6,
                top: 4,
                child: _Dot(color: scheme.primary),
              ),
              KeelConnection.ended => Positioned(
                right: 6,
                top: 4,
                child: _Dot(color: scheme.error),
              ),
            },
          ],
        );
      },
    );
  }
}

/// El estado del respaldo, siempre a la vista.
///
/// Nada respalda solo, así que sin este punto "ya está guardado" y "está
/// guardado en un lugar que sobrevive a esta máquina" se ven exactamente
/// igual —incluso días después del último respaldo—. El punto es la
/// diferencia.
class _VaultRailButton extends StatelessWidget {
  const _VaultRailButton({required this.onPressed, this.selected = false});

  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<SystemVaultViewModel, SystemVaultState>(
      viewmodel: SystemVaultService.instance.notifier,
      build: (vault, viewmodel, keep) {
        final t = AppLocalizations.of(context);
        final warning = vault.warning;
        return Stack(
          alignment: Alignment.topRight,
          children: [
            _RailButton(
              label: vault.busy ? t.backupBusy : t.backupLabel,
              icon: Icons.backup_outlined,
              busy: vault.busy,
              tooltip: vault.busy ? t.backupSaving : (warning ?? t.backupReady),
              onPressed: onPressed,
              selected: selected,
            ),
            // Mientras corre no se muestra: el aviso habla del estado
            // ANTERIOR y todavía no se recalculó.
            if (warning != null && !vault.busy)
              Positioned(
                right: 6,
                top: 4,
                child: _Dot(color: Theme.of(context).colorScheme.error),
              ),
          ],
        );
      },
    );
  }
}
