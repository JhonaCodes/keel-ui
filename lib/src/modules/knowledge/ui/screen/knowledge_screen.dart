import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/knowledge/model/knowledge_base.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/knowledge/ui/screen/knowledge_base_form_screen.dart';
import 'package:keel_ui/src/modules/knowledge/ui/widget/knowledge_document_view.dart';
import 'package:keel_ui/src/modules/knowledge/ui/widget/knowledge_tree.dart';
import 'package:keel_ui/src/modules/knowledge/viewmodel/knowledge_viewmodel.dart';

/// El área de Saber: un lector, no una lista de catálogo. Las bases con su
/// árbol a la izquierda —con buscador sobre todas— y el documento abierto a
/// la derecha; sin documento, las bases con su origen. Ver
/// `docs/features/16-knowledge-bases.md`.
class KnowledgeScreen extends StatelessWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text(
          t.labelKnowledgeBases,
          style: const TextStyle(fontSize: 16, fontWeight: .w600),
        ),
        actions: [
          const _SyncAllButton(),
          IconButton(
            tooltip: t.buttonNewKnowledgeBase,
            icon: const Icon(Icons.add, size: 18),
            onPressed: () => openKnowledgeBaseFormScreen(context),
          ),
          const SizedBox(width: 8),
        ],
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      body: ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
        viewmodel: CatalogListService.instance.notifier,
        build: (lists, catalog, keep) =>
            ReactiveViewModelBuilder<KnowledgeViewModel, KnowledgeState>(
              viewmodel: KnowledgeService.instance.notifier,
              build: (state, viewmodel, keep) => Column(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: .start,
                      children: [
                        SizedBox(
                          width: 300,
                          child: KnowledgeTree(
                            state: state,
                            viewmodel: viewmodel,
                          ),
                        ),
                        const VerticalDivider(width: 1, color: AppColors.rule),
                        Expanded(
                          child: switch (state.selectedDocument) {
                            final document? => KnowledgeDocumentView(
                              document: document,
                            ),
                            null => _BasesOverview(bases: state.bases),
                          },
                        ),
                      ],
                    ),
                  ),
                  if (state.status.isNotEmpty) _StatusBar(status: state.status),
                ],
              ),
            ),
      ),
    );
  }
}

/// Actualizar todas las bases; mientras alguna se sincroniza, un indicador.
class _SyncAllButton extends StatelessWidget {
  const _SyncAllButton();

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<KnowledgeViewModel, KnowledgeState>(
        viewmodel: KnowledgeService.instance.notifier,
        build: (state, viewmodel, keep) => IconButton(
          tooltip: AppLocalizations.of(context).knowledgeSyncAll,
          icon: switch (state.syncing.isEmpty) {
            true => const Icon(Icons.refresh, size: 18),
            false => const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brass,
              ),
            ),
          },
          onPressed: state.syncing.isEmpty ? viewmodel.syncAll : null,
        ),
      );
}

/// Sin documento elegido: las bases con su origen y cuántos documentos
/// tienen, para que el panel derecho diga algo en vez de pedir un clic.
class _BasesOverview extends StatelessWidget {
  const _BasesOverview({required this.bases});

  final List<KnowledgeBase> bases;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      children: [
        CatalogDetailText(t.knowledgePickDocument, soft: true),
        const SizedBox(height: 12),
        ...bases.map((base) => _BaseSummary(base: base)),
      ],
    );
  }
}

class _BaseSummary extends StatelessWidget {
  const _BaseSummary({required this.base});

  final KnowledgeBase base;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = KnowledgeService.instance.notifier;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: .start,
        spacing: 2,
        children: [
          Text(
            base.name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: .w600,
              color: AppColors.ink,
            ),
          ),
          if (base.description.isNotEmpty)
            CatalogDetailText(base.description, soft: true),
          Text(
            base.toSummaryLine(t, viewmodel.documentCountOf(base)),
            maxLines: 1,
            overflow: .ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: AppColors.panel,
      border: Border(top: BorderSide(color: AppColors.rule)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(
      status,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  );
}

extension KnowledgeBaseOrigin on KnowledgeBase {
  /// De dónde salen sus documentos: la URL del repo (con su rama) o la
  /// carpeta del disco.
  String toOrigin() => switch (source) {
    KnowledgeSource.git when gitBranch.isNotEmpty => '$gitUrl @ $gitBranch',
    KnowledgeSource.git => gitUrl,
    KnowledgeSource.local => localPath,
  };

  /// «Repo git · github.com/o/r @ main · 42 docs», sin las partes vacías.
  String toSummaryLine(AppLocalizations t, int documentCount) => [
    source.toLabel(t),
    toOrigin(),
    t.knowledgeDocs(documentCount),
  ].where((part) => part.isNotEmpty).join(' · ');
}
