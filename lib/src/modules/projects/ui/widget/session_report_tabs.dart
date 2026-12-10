import 'package:flutter/material.dart';

import 'package:keel_core/modules/projects/model/migration_coverage.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_tools_entry.dart';
import 'package:keel_ui/src/modules/projects/model/thread/session_timeline_view.dart';
import 'package:keel_ui/src/modules/projects/ui/widget/session_timeline_list.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/projects/viewmodel/session_thread_viewmodel.dart';

/// «Cambios»: todos los archivos que cambió la sesión, uno por archivo con
/// su primer «antes» y su último «después».
class SessionChangesTab extends StatelessWidget {
  const SessionChangesTab({
    super.key,
    required this.projectId,
    required this.view,
  });

  final String projectId;
  final SessionTimelineView view;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final changes = view.timeline.fileChanges;
    if (changes.isEmpty) return _EmptyTab(text: t.threadChangesEmpty);
    return _TabColumn(
      children: [
        StepChangesCard(
          changes: changes,
          title: t.threadSessionChangesTitle,
          actions: SessionThreadService.instance.notifier.fileActionsOf(
            projectId,
          ),
        ),
      ],
    );
  }
}

/// «Herramientas»: las llamadas de toda la sesión, agrupadas por
/// internas, skills, MCP y Keel, con sus totales. Plana y a demanda: una
/// sesión larga tiene cientos.
class SessionToolsTab extends StatelessWidget {
  const SessionToolsTab({super.key, required this.view});

  final SessionTimelineView view;

  @override
  Widget build(BuildContext context) {
    final entries = view.toolEntries;
    if (entries.isEmpty) {
      return _EmptyTab(text: AppLocalizations.of(context).threadToolsEmpty);
    }
    return LayoutBuilder(
      builder: (context, constraints) => ListView.builder(
        padding: EdgeInsets.symmetric(
          horizontal: TimelineColumn.sideInset(constraints.maxWidth),
          vertical: 18,
        ),
        itemCount: entries.length,
        itemBuilder: (context, index) => switch (entries[index]) {
          final SessionToolsGroupHead head => _GroupHead(head: head),
          SessionToolsCall(:final row) => ToolCallRow(row: row),
        },
      ),
    );
  }
}

class _GroupHead extends StatelessWidget {
  const _GroupHead({required this.head});

  final SessionToolsGroupHead head;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 2),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: 6,
        children: [
          Text(
            t.threadTabCount(head.category.toLabel(t), head.count),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
          ToolTotalsStrip(totals: head.totals, count: head.count),
        ],
      ),
    );
  }
}

/// «Uso»: contexto y tiempo por agente y, si el caso es una migración, su
/// matriz de cobertura.
class SessionUsageTab extends StatelessWidget {
  const SessionUsageTab({
    super.key,
    required this.view,
    required this.coverage,
  });

  final SessionTimelineView view;
  final List<MigrationCoverageItem> coverage;

  @override
  Widget build(BuildContext context) {
    final usage = view.timeline.usage;
    if (usage.isEmpty && coverage.isEmpty) {
      return _EmptyTab(text: AppLocalizations.of(context).threadUsageEmpty);
    }
    return _TabColumn(
      children: [
        if (usage.isNotEmpty) SessionUsageCard(rows: usage),
        if (coverage.isNotEmpty) CoverageMatrixCard(items: coverage),
      ],
    );
  }
}

/// Las tarjetas de una pestaña, en la columna de lectura del hilo.
class _TabColumn extends StatelessWidget {
  const _TabColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SelectionArea(
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: TimelineColumn.sideInset(constraints.maxWidth),
          vertical: 18,
        ),
        children: [
          Column(crossAxisAlignment: .stretch, spacing: 12, children: children),
        ],
      ),
    ),
  );
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: .center,
        style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
      ),
    ),
  );
}
