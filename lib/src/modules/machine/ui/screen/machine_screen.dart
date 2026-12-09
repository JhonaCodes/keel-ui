import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/integrations/app_update/app_update.dart';
import 'package:keel_core/integrations/plan_usage/plan_usage.dart';
import 'package:keel_core/integrations/machine/machine.dart';
import 'package:keel_core/integrations/usage_ledger/usage_ledger_data.dart';
import 'package:keel_ui/src/integrations/usage_ledger/usage_ledger.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/machine/model/plan_accounts_state.dart';
import 'package:keel_ui/src/modules/machine/model/machine_snapshot.dart';
import 'package:keel_ui/src/modules/machine/model/machine_tab.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/plan_account_form.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/plan_account_usage.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/machine_metric.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/machine_tabs.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/usage_bars.dart';
import 'package:keel_ui/src/modules/machine/viewmodel/plan_accounts_viewmodel.dart';
import 'package:keel_ui/src/modules/machine/viewmodel/machine_viewmodel.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Qué tenés instalado, cuánto gastó Keel y cómo está el fierro.
class MachineScreen extends StatefulWidget {
  const MachineScreen({super.key});

  @override
  State<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends State<MachineScreen> {
  @override
  void initState() {
    super.initState();
    MachineService.instance.notifier.startWatching();
  }

  @override
  void dispose() {
    MachineService.instance.notifier.stopWatching();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MachineTabs(
      title: AppLocalizations.of(context).pageTitleMachineTitle,
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextButton.icon(
            onPressed: MachineService.instance.notifier.checkAgain,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Revisar de nuevo'),
          ),
        ),
      ],
      pages: const {
        MachineTab.accounts: _PlanAccounts(),
        MachineTab.usage: _Usage(),
        MachineTab.installed: _Installed(),
        MachineTab.hardware: _Equipment(),
      },
    );
  }
}

/// Lo que corre en esta máquina: la versión de Keel y los CLIs que encontró.
class _Installed extends StatelessWidget {
  const _Installed();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<MachineViewModel, MachineSnapshot>(
      viewmodel: MachineService.instance.notifier,
      build: (snapshot, viewmodel, keep) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Primero Keel: «¿qué estoy corriendo?» es la pregunta de esta
          // pestaña, y la única que además tiene algo para hacer al respecto.
          const KeelVersionSection(),
          _Head(
            'Servicios',
            trailing: snapshot.services.isEmpty
                ? null
                : '${snapshot.supportedCount} con adaptador',
          ),
          if (snapshot.probing && snapshot.services.isEmpty)
            const _Loading()
          else
            for (final service in snapshot.services)
              _ServiceRow(service: service),
          const SizedBox(height: 10),
          _Note(AppLocalizations.of(context).messageDetectionNotIntegration),
        ],
      ),
    );
  }
}

/// El fierro, ahora mismo.
class _Equipment extends StatelessWidget {
  const _Equipment();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<MachineViewModel, MachineSnapshot>(
      viewmodel: MachineService.instance.notifier,
      build: (snapshot, viewmodel, keep) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Head('Fierro', trailing: 'ahora mismo'),
          _Hardware(machine: snapshot.machine),
        ],
      ),
    );
  }
}

/// Las cuentas de Claude, Codex y OpenRouter: cuánto lleva cada una, cuál
/// usan los turnos de cada proveedor, y su sesión.
class _PlanAccounts extends StatelessWidget {
  const _PlanAccounts();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<PlanAccountsViewModel, PlanAccountsState>(
      viewmodel: PlanAccountsService.instance.notifier,
      build: (state, viewmodel, keep) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Head('Cuentas', trailing: 'consumo del plan · en uso'),
          if (!state.loaded)
            const _Loading()
          else
            for (final provider in PlanProvider.values)
              if (state.accountsOf(provider) case final accounts
                  when accounts.isNotEmpty) ...[
                _ProviderHead(provider.label),
                for (final usage in accounts)
                  PlanAccountUsage(
                    usage: usage,
                    active: state.isActive(usage.account),
                    busy: state.isBusy(usage.account),
                    onUse: provider.hasAccounts
                        ? () => viewmodel.use(usage.account)
                        : null,
                    onSignIn: provider.hasAccounts
                        ? () => viewmodel.signIn(usage.account)
                        : null,
                    onSignOut: provider.hasAccounts
                        ? () => _confirmSignOut(context, viewmodel, usage)
                        : null,
                    onRemove: usage.account.isDefault
                        ? null
                        : () => _confirmRemove(context, viewmodel, usage),
                  ),
                if (provider.hasAccounts)
                  PlanAccountForm(
                    provider: provider,
                    onAdd: (name) => viewmodel.addAccount(provider, name),
                  ),
                const SizedBox(height: 14),
              ],
          if (state.notice.isNotEmpty) ...[
            _Note(state.notice),
            const SizedBox(height: 6),
          ],
          const _Note(
            'Claude y Codex se leen de su CLI, como /usage, y no gastan '
            'turnos; OpenRouter, de su API con la clave de la bóveda. Marca '
            'la cuenta que usan los turnos de cada proveedor: el riel '
            'muestra el consumo de esa.',
          ),
        ],
      ),
    );
  }

  static Future<void> _confirmSignOut(
    BuildContext context,
    PlanAccountsViewModel viewmodel,
    PlanUsage usage,
  ) async {
    final confirmed = await confirmWithCard(
      context,
      title: 'Cerrar la sesión de «${usage.account.name}»',
      body: usage.identity.isEmpty ? null : usage.identity,
      reassurance: 'La cuenta queda en la lista y vuelve a entrar con un clic.',
      confirmLabel: 'Cerrar sesión',
    );
    if (confirmed) await viewmodel.signOut(usage.account);
  }

  static Future<void> _confirmRemove(
    BuildContext context,
    PlanAccountsViewModel viewmodel,
    PlanUsage usage,
  ) async {
    final confirmed = await confirmWithCard(
      context,
      title: 'Quitar la cuenta «${usage.account.name}»',
      details: [(lead: usage.account.configDir, rest: ' se borra')],
      monospaceDetails: true,
      reassurance:
          'Cierra su sesión en esta máquina; la cuenta del proveedor no se '
          'toca, y la configuración compartida tampoco: son enlaces.',
      confirmLabel: 'Quitar',
      destructive: true,
    );
    if (confirmed) await viewmodel.remove(usage.account);
  }
}

class _ProviderHead extends StatelessWidget {
  const _ProviderHead(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Text(label, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

/// El consumo: el gráfico por día y el corte por motor.
class _Usage extends StatelessWidget {
  const _Usage();

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<UsageLedgerViewModel, UsageLedgerState>(
      viewmodel: UsageLedgerService.instance.notifier,
      build: (state, viewmodel, keep) {
        final days = rollupByDay(state.entries, today: DateTime.now());
        final models = modelsIn(days);
        final engines = rollupByEngine(state.entries);
        final total = days.fold(0, (sum, day) => sum + day.total);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Head(
              AppLocalizations.of(context).labelConsumption,
              trailing: total == 0 ? null : '${_tokens(total)} tokens',
            ),
            UsageBars(days: days, models: models),
            if (models.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final model in models) _LegendDot(model: model),
                ],
              ),
            ],
            const SizedBox(height: 18),
            if (engines.isEmpty)
              _Note(AppLocalizations.of(context).messageNoConsumptionYet)
            else ...[
              _EngineTable(engines: engines),
              const SizedBox(height: 10),
              _Note(
                'Es el consumo de Keel, no el de tu cuenta: solo puede sumar '
                'lo que salió por acá. Y el historial empieza el día que se '
                'instaló esta pantalla.',
              ),
            ],
          ],
        );
      },
    );
  }
}

class _EngineTable extends StatelessWidget {
  const _EngineTable({required this.engines});

  final List<EngineUsage> engines;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final head = TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: 9.5,
      letterSpacing: 0.9,
      color: scheme.outline,
    );
    const cell = TextStyle(fontFamily: AppFonts.mono, fontSize: 11.5);

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.4),
        1: FlexColumnWidth(1),
        2: FlexColumnWidth(1.2),
        3: FlexColumnWidth(1.2),
        4: FlexColumnWidth(1.4),
      },
      children: [
        TableRow(
          children: [
            Text('MOTOR', style: head),
            Text('TURNOS', style: head),
            Text('ENTRADA', style: head),
            Text('SALIDA', style: head),
            Text(AppLocalizations.of(context).labelCacheReadShort, style: head),
          ],
        ),
        for (final engine in engines)
          TableRow(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Text(engine.provider, style: cell),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                // Los turnos parados o caídos gastaron y no informaron nada.
                // Sumados en silencio bajarían el promedio por turno sin
                // explicar por qué, así que se dicen al lado del total.
                child: Text(
                  engine.unmeasured || engine.unmeasuredTurns == 0
                      ? '${engine.turns}'
                      : '${engine.turns}  (${engine.unmeasuredTurns} s/m)',
                  style: cell,
                ),
              ),
              if (engine.unmeasured)
                // Una sola celda con la verdad, en vez de tres ceros. Un cero
                // al lado de otro motor se lee "salió gratis"; lo que pasa es
                // que su CLI no informa nada.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(
                    AppLocalizations.of(context).messageNoTokenCount,
                    style: cell.copyWith(color: scheme.outline),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(_tokens(engine.inputTokens), style: cell),
                ),
              if (engine.unmeasured)
                const SizedBox.shrink()
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(_tokens(engine.outputTokens), style: cell),
                ),
              if (engine.unmeasured)
                const SizedBox.shrink()
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(_tokens(engine.cacheReadTokens), style: cell),
                ),
            ],
          ),
      ],
    );
  }
}

class _Hardware extends StatelessWidget {
  const _Hardware({required this.machine});

  final MachineState machine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (machine.cpu.isEmpty) return const _Loading();

    final running = machine.processes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MachineMetric(
                label: 'Procesador',
                value: machine.cpu.replaceFirst('Apple ', ''),
                detail: '${machine.cores} núcleos',
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: MachineMetric(
                label: 'Carga',
                value: machine.load.toStringAsFixed(2).replaceAll('.', ','),
                detail:
                    'de ${AppLocalizations.of(context).labelCoresShort(machine.cores)}',
                ratio: machine.loadRatio,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: MachineMetric(
                label: 'Memoria',
                value: _gigabytes(machine.memoryUsedBytes),
                detail: 'de ${_gigabytes(machine.memoryTotalBytes)} GB',
                ratio: machine.memoryRatio,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: MachineMetric(
                label: 'Keel',
                value: '$running',
                detail: running == 1 ? 'turno corriendo' : 'turnos corriendo',
              ),
            ),
          ],
        ),
        if (machine.processes.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final process in machine.processes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      '${process.pid}',
                      style: TextStyle(
                        fontFamily: AppFonts.mono,
                        fontSize: 11,
                        color: scheme.outline,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 90,
                    child: Text(
                      process.command.split('/').last,
                      style: const TextStyle(
                        fontFamily: AppFonts.mono,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(
                      '${process.cpuPercent.toStringAsFixed(1)} %',
                      style: const TextStyle(
                        fontFamily: AppFonts.mono,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: Text(
                      '${(process.residentBytes / 1048576).round()} MB',
                      style: const TextStyle(
                        fontFamily: AppFonts.mono,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      RunningProcesses.labelOf(process.pid),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  String _gigabytes(int bytes) =>
      (bytes / 1073741824).toStringAsFixed(1).replaceAll('.', ',');
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service});

  final CliService service;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (chipLabel, chipColor) = switch (service) {
      CliService(installed: true, supported: true) => (
        'soportado',
        scheme.tertiary,
      ),
      CliService(installed: true) => (
        'detectado, sin adaptador',
        scheme.outline,
      ),
      _ => ('no instalado', scheme.outline),
    };

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            child: Text(
              service.binary,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 12,
                color: service.installed ? scheme.onSurface : scheme.outline,
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: Text(
              service.version.isEmpty ? '—' : service.version,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 11,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              service.installed
                  ? service.path
                  : AppLocalizations.of(context).messageNotInPath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 10.5,
                color: scheme.outline,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(chipLabel, style: TextStyle(fontSize: 11, color: chipColor)),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.model});

  final String model;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, color: colorForModel(model)),
        const SizedBox(width: 6),
        Text(
          model,
          style: TextStyle(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 1.8),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.outline,
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.label, {this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: 10,
      letterSpacing: 1.2,
      color: scheme.outline,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Row(
        children: [
          Text(label.toUpperCase(), style: style),
          const SizedBox(width: 8),
          Expanded(child: Divider(height: 1, color: scheme.outlineVariant)),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Text(trailing!, style: style),
          ],
        ],
      ),
    );
  }
}

String _tokens(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} M';
  }
  if (value >= 1000) return '${(value / 1000).round()} k';
  return '$value';
}
