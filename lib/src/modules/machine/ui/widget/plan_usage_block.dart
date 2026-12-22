import 'package:flutter/material.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/integrations/plan_usage/plan_usage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/machine/model/plan_accounts_state.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_line.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_meter_line.dart';
import 'package:keel_ui/src/modules/machine/ui/plan_usage_presentation.dart';
import 'package:keel_ui/src/modules/machine/ui/widget/local_model_usage.dart';
import 'package:keel_ui/src/modules/machine/viewmodel/plan_accounts_viewmodel.dart';

/// Las medidas del bloque, sacadas del CSS del mockup aprobado.
abstract final class _UsageMetrics {
  static const maxHeight = 240.0;
  static const gap = 9.0;
  static const titleSize = 12.0;
  static const nameSize = 12.5;
  static const meterSize = 11.5;
  static const noteSize = 11.0;
  static const tagSize = 10.5;
  static const logo = 16.0;
  static const logoRadius = 4.0;
  static const logoSize = 9.5;
  static const meterLabel = 52.0;
  static const meterValue = 40.0;
  static const bar = 5.0;
  static const barRadius = 3.0;

  /// Donde arranca la barra: la línea de reinicio se alinea con ella.
  static const footnoteIndent = 60.0;

  /// Donde arranca el nombre, pasado el logo.
  static const staleIndent = 23.0;
}

/// «Uso de planes», al pie del sidebar: la cuenta en uso desplegada, con
/// sesión y semana en barras y la hora de reinicio; las demás, una línea
/// cada una. Todo el bloque es un botón que abre Máquina, que es donde se
/// cambia de cuenta.
class PlanUsageBlock extends StatelessWidget {
  const PlanUsageBlock({super.key, required this.onOpenMachine});

  final VoidCallback onOpenMachine;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ReactiveViewModelBuilder<PlanAccountsViewModel, PlanAccountsState>(
      viewmodel: PlanAccountsService.instance.notifier,
      build: (state, viewmodel, keep) {
        final digest = state.sidebarDigest;
        return Tooltip(
          message: t.usageTooltipOpenMachine,
          waitDuration: const Duration(milliseconds: 800),
          child: InkWell(
            onTap: onOpenMachine,
            hoverColor: scheme.surfaceContainerHigh,
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              constraints: const BoxConstraints(
                maxHeight: _UsageMetrics.maxHeight,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Column(
                      crossAxisAlignment: .stretch,
                      spacing: _UsageMetrics.gap,
                      children: [
                        const _UsageHeader(),
                        if (digest.isReading) _UsageNote(label: t.usageReading),
                        if (digest.isEmpty)
                          _UsageNote(label: t.usageNoAccounts),
                        if (digest.featured case final line?)
                          _FeaturedAccount(line: line),
                        ...digest.folded.map(
                          (line) => _FoldedAccount(line: line),
                        ),
                      ],
                    ),
                    const LocalModelUsage(gap: _UsageMetrics.gap),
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

/// «Plan usage» y, a la derecha, «Machine» en dorado: adónde lleva el clic.
class _UsageHeader extends StatelessWidget {
  const _UsageHeader();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: _UsageMetrics.titleSize,
      color: scheme.onSurfaceVariant,
    );
    return Row(
      children: [
        Expanded(child: Text(t.usageTitle, style: style)),
        Text(t.navMachine, style: style?.copyWith(color: scheme.primary)),
      ],
    );
  }
}

/// Una línea suelta de texto apagado: leyendo, o sin cuentas.
class _UsageNote extends StatelessWidget {
  const _UsageNote({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label,
      style: theme.textTheme.bodySmall?.copyWith(
        fontSize: _UsageMetrics.noteSize,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// La cuenta en uso, desplegada: su nombre con la etiqueta «en uso», una
/// barra por medidor y cuándo reinicia.
class _FeaturedAccount extends StatelessWidget {
  const _FeaturedAccount({required this.line});

  final PlanUsageLine line;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final noteStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: _UsageMetrics.noteSize,
      color: scheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 5,
      children: [
        _FeaturedHeader(line: line),
        ...line.meters.map((meter) => _MeterRow(meter: meter)),
        if (line.hasFootnote)
          Padding(
            padding: const EdgeInsets.only(left: _UsageMetrics.footnoteIndent),
            child: Text(line.toFootnote(t, locale), style: noteStyle),
          ),
        if (line.stale)
          Padding(
            padding: const EdgeInsets.only(left: _UsageMetrics.staleIndent),
            child: Text(line.toStaleNote(t, locale), style: noteStyle),
          ),
      ],
    );
  }
}

/// Logo, «Claude · work» y la etiqueta «en uso».
class _FeaturedHeader extends StatelessWidget {
  const _FeaturedHeader({required this.line});

  final PlanUsageLine line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _ProviderLogo(provider: line.provider),
        const SizedBox(width: 7),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: line.provider.label),
                if (line.accountName case final name?) ...[
                  const TextSpan(text: PlanUsageGlyphs.separator),
                  TextSpan(text: name),
                ],
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: _UsageMetrics.nameSize,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        if (line.inUse) const _InUseTag(),
      ],
    );
  }
}

/// La etiqueta dorada «en uso».
class _InUseTag extends StatelessWidget {
  const _InUseTag();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      // Es un estado: pastilla (ver [AppRadius]).
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        AppLocalizations.of(context).usageInUse,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: _UsageMetrics.tagSize,
          fontWeight: .w600,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}

/// La letra del proveedor sobre su color, como en Máquina.
class _ProviderLogo extends StatelessWidget {
  const _ProviderLogo({required this.provider});

  final PlanProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: _UsageMetrics.logo,
      height: _UsageMetrics.logo,
      alignment: .center,
      decoration: BoxDecoration(
        color: provider.toLogoColor(scheme),
        borderRadius: BorderRadius.circular(_UsageMetrics.logoRadius),
      ),
      child: Text(
        provider.toLogoLetter(),
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: _UsageMetrics.logoSize,
          fontWeight: .w700,
          color: scheme.onPrimary,
        ),
      ),
    );
  }
}

/// «Session ▬▬▬───── 37%»: verde con holgura, dorado desde 70 %, rojo
/// desde 90 %.
class _MeterRow extends StatelessWidget {
  const _MeterRow({required this.meter});

  final PlanUsageMeterLine meter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: _UsageMetrics.meterSize,
      color: scheme.onSurfaceVariant,
    );
    return Row(
      spacing: 8,
      children: [
        SizedBox(
          width: _UsageMetrics.meterLabel,
          child: Text(
            meter.kind.toLabel(AppLocalizations.of(context)),
            style: style,
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_UsageMetrics.barRadius),
            child: LinearProgressIndicator(
              value: meter.ratio,
              minHeight: _UsageMetrics.bar,
              backgroundColor: scheme.outlineVariant,
              color: meter.level.toBarColor(scheme),
            ),
          ),
        ),
        SizedBox(
          width: _UsageMetrics.meterValue,
          child: Text(
            meter.percent.toUsagePercent(),
            textAlign: .right,
            style: style?.copyWith(
              fontWeight: .w600,
              color: meter.level.toValueColor(scheme),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Una cuenta plegada: «C  Claude · **personal**      12% · 40%».
class _FoldedAccount extends StatelessWidget {
  const _FoldedAccount({required this.line});

  final PlanUsageLine line;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: _UsageMetrics.titleSize,
      color: scheme.onSurfaceVariant,
    );
    final strong = TextStyle(fontWeight: .w500, color: scheme.onSurface);
    return Tooltip(
      message: line.stale ? line.toStaleNote(t, locale) : '',
      child: Row(
        spacing: 7,
        children: [
          _ProviderLogo(provider: line.provider),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (line.accountName case final name?) ...[
                    TextSpan(text: line.provider.label),
                    const TextSpan(text: PlanUsageGlyphs.separator),
                    TextSpan(text: name, style: strong),
                  ] else
                    TextSpan(text: line.provider.label, style: strong),
                  if (line.hasFoldedDetail) ...[
                    const TextSpan(text: PlanUsageGlyphs.separator),
                    TextSpan(text: line.toFoldedDetail(t, locale)),
                  ],
                ],
              ),
              maxLines: 1,
              overflow: .ellipsis,
              style: style,
            ),
          ),
          Text(
            line.toFoldedValues(locale),
            style: style?.copyWith(
              color: line.worstLevel.toFoldedColor(scheme),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
