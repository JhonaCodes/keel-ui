import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/knowledge/model/knowledge_base.dart';
import 'package:keel_core/modules/knowledge/model/knowledge_document.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';
import 'package:keel_ui/src/modules/knowledge/ui/screen/knowledge_base_form_screen.dart';
import 'package:keel_ui/src/modules/knowledge/viewmodel/knowledge_viewmodel.dart';

/// El árbol del Saber: el buscador arriba, las bases en la raíz con cuántos
/// documentos tienen, sus carpetas desplegables y sus documentos como hojas.
/// Qué está desplegado es estado de vista y vive acá; qué se ve (con o sin
/// búsqueda) lo arma el ViewModel. Buscando, todo se muestra desplegado.
class KnowledgeTree extends StatefulWidget {
  const KnowledgeTree({
    super.key,
    required this.state,
    required this.viewmodel,
  });

  final KnowledgeState state;
  final KnowledgeViewModel viewmodel;

  @override
  State<KnowledgeTree> createState() => _KnowledgeTreeState();
}

class _KnowledgeTreeState extends State<KnowledgeTree> {
  /// Claves desplegadas: el id de la base para su raíz, y
  /// `<baseId>::<rutaRelativa>` para cada carpeta de adentro.
  final _expanded = <String>{};

  void _toggle(String key) => setState(() {
    _expanded.contains(key) ? _expanded.remove(key) : _expanded.add(key);
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = widget.viewmodel;
    final bases = viewmodel.visibleBases;
    final view = _TreeView(
      expanded: _expanded,
      searching: viewmodel.isSearching,
      selected: widget.state.selectedDocument,
      onToggle: _toggle,
      onSelect: viewmodel.selectDocument,
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: _KnowledgeSearchField(),
        ),
        Expanded(
          child: switch ((widget.state.bases.isEmpty, bases.isEmpty)) {
            (true, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: CatalogDetailText(t.knowledgeEmpty, soft: true),
            ),
            (false, true) => CatalogEmpty(
              title: t.catalogNoResultsTitle(
                CatalogListService.instance.notifier
                    .viewOf(KnowledgeViewModel.listKey)
                    .query,
              ),
              body: t.knowledgeNoResultsBody,
            ),
            (false, false) => ListView(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
              children: [
                ...bases.map(
                  (base) => _BaseBranch(
                    base: base,
                    nodes: viewmodel.visibleNodesOf(base),
                    documentCount: viewmodel.documentCountOf(base),
                    problem: viewmodel.problemOf(base),
                    syncing: widget.state.syncing.contains(base.id),
                    view: view,
                    onSync: () => viewmodel.syncBase(base.id),
                  ),
                ),
              ],
            ),
          },
        ),
      ],
    );
  }
}

/// Lo que todas las filas del árbol leen del estado de vista: qué está
/// desplegado, si se está buscando y qué documento está abierto. Solo
/// presentación: no se guarda.
class _TreeView {
  const _TreeView({
    required this.expanded,
    required this.searching,
    required this.selected,
    required this.onToggle,
    required this.onSelect,
  });

  final Set<String> expanded;
  final bool searching;
  final KnowledgeDocument? selected;
  final ValueChanged<String> onToggle;
  final Future<void> Function(String baseId, String relativePath) onSelect;

  bool isExpanded(String key) => searching || expanded.contains(key);

  bool isSelected(String baseId, String relativePath) =>
      selected?.baseId == baseId && selected?.relativePath == relativePath;
}

/// El buscador sobre todas las bases. Escribe la búsqueda en
/// [CatalogListService], igual que el de las listas de catálogo.
class _KnowledgeSearchField extends StatelessWidget {
  const _KnowledgeSearchField();

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: (value) => CatalogListService.instance.notifier.setQuery(
      KnowledgeViewModel.listKey,
      value,
    ),
    style: const TextStyle(fontSize: 13),
    decoration: InputDecoration(
      isDense: true,
      hintText: AppLocalizations.of(context).knowledgeSearchHint,
      hintStyle: const TextStyle(color: AppColors.inkFaint, fontSize: 13),
      prefixIcon: const Icon(Icons.search, size: 16, color: AppColors.inkFaint),
      prefixIconConstraints: const BoxConstraints(minWidth: 34),
      filled: true,
      fillColor: AppColors.panel,
      contentPadding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.userBubbleBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.brass),
      ),
    ),
  );
}

/// Una base con su árbol debajo cuando está desplegada.
class _BaseBranch extends StatelessWidget {
  const _BaseBranch({
    required this.base,
    required this.nodes,
    required this.documentCount,
    required this.problem,
    required this.syncing,
    required this.view,
    required this.onSync,
  });

  final KnowledgeBase base;
  final List<KnowledgeNode> nodes;
  final int documentCount;
  final String problem;
  final bool syncing;
  final _TreeView view;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final expanded = view.isExpanded(base.id);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _BaseRow(
          base: base,
          documentCount: documentCount,
          problem: problem,
          expanded: expanded,
          syncing: syncing,
          onToggle: () => view.onToggle(base.id),
          onSync: onSync,
        ),
        if (expanded)
          ...nodes.map(
            (node) =>
                _NodeBranch(baseId: base.id, node: node, depth: 1, view: view),
          ),
      ],
    );
  }
}

/// La fila de una base: nombre, cuántos documentos tiene y sus acciones.
class _BaseRow extends StatelessWidget {
  const _BaseRow({
    required this.base,
    required this.documentCount,
    required this.problem,
    required this.expanded,
    required this.syncing,
    required this.onToggle,
    required this.onSync,
  });

  final KnowledgeBase base;
  final int documentCount;
  final String problem;
  final bool expanded;
  final bool syncing;
  final VoidCallback onToggle;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locked = CatalogLocksService.instance.notifier.isLocked(
      CatalogLockKind.knowledgeBase,
      base.name,
    );
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 2, 6),
        child: Row(
          spacing: 6,
          children: [
            Icon(
              expanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
              size: 16,
              color: expanded ? AppColors.brass : AppColors.inkFaint,
            ),
            Expanded(
              child: _BaseTitle(
                name: base.name,
                documents: t.knowledgeDocs(documentCount),
                problem: problem,
              ),
            ),
            switch (syncing) {
              true => const SizedBox.square(
                dimension: 28,
                child: Padding(
                  padding: EdgeInsets.all(7),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.brass,
                  ),
                ),
              ),
              false => CatalogIconAction(
                icon: Icons.refresh,
                tooltip: base.source.toSyncTooltip(t),
                onPressed: onSync,
              ),
            },
            CatalogIconAction(
              icon: Icons.tune,
              tooltip: t.knowledgeEditBase,
              onPressed: locked
                  ? null
                  : () => openKnowledgeBaseFormScreen(context, initial: base),
            ),
            CatalogLockButton(
              kind: CatalogLockKind.knowledgeBase,
              name: base.name,
              size: 16,
              compact: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _BaseTitle extends StatelessWidget {
  const _BaseTitle({
    required this.name,
    required this.documents,
    required this.problem,
  });

  final String name;
  final String documents;
  final String problem;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      Row(
        spacing: 8,
        children: [
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: .w600,
                color: AppColors.ink,
              ),
            ),
          ),
          Text(
            documents,
            style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
          ),
        ],
      ),
      if (problem.isNotEmpty)
        Text(
          problem,
          maxLines: 2,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 11.5, color: AppColors.errInk),
        ),
    ],
  );
}

/// Una carpeta o un documento, con sus hijos debajo si es una carpeta
/// desplegada.
class _NodeBranch extends StatelessWidget {
  const _NodeBranch({
    required this.baseId,
    required this.node,
    required this.depth,
    required this.view,
  });

  final String baseId;
  final KnowledgeNode node;
  final int depth;
  final _TreeView view;

  @override
  Widget build(BuildContext context) {
    final key = '$baseId::${node.relativePath}';
    final expanded = node.isDirectory && view.isExpanded(key);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _NodeRow(
          node: node,
          depth: depth,
          expanded: expanded,
          selected: view.isSelected(baseId, node.relativePath),
          onTap: () => node.isDirectory
              ? view.onToggle(key)
              : view.onSelect(baseId, node.relativePath),
        ),
        if (expanded)
          ...node.children.map(
            (child) => _NodeBranch(
              baseId: baseId,
              node: child,
              depth: depth + 1,
              view: view,
            ),
          ),
      ],
    );
  }
}

/// La fila de una carpeta o un documento, sangrada según su profundidad.
class _NodeRow extends StatelessWidget {
  const _NodeRow({
    required this.node,
    required this.depth,
    required this.expanded,
    required this.selected,
    required this.onTap,
  });

  final KnowledgeNode node;
  final int depth;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      decoration: BoxDecoration(
        color: selected ? AppColors.raise : null,
        borderRadius: BorderRadius.circular(6),
      ),
      padding: EdgeInsets.fromLTRB(4.0 + depth * 14, 4, 8, 4),
      child: Row(
        spacing: 6,
        children: [
          SizedBox(
            width: 14,
            child: node.isDirectory
                ? Icon(
                    expanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                    size: 14,
                    color: AppColors.inkFaint,
                  )
                : null,
          ),
          Icon(
            node.toIcon(expanded: expanded),
            size: 14,
            color: selected ? AppColors.brass : AppColors.inkSoft,
          ),
          Expanded(
            child: Text(
              node.name,
              maxLines: 1,
              overflow: .ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? .w600 : .w400,
                color: selected ? AppColors.ink : AppColors.inkSoft,
              ),
            ),
          ),
          if (node.isDirectory)
            Text(
              '${node.documentCount}',
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
        ],
      ),
    ),
  );
}

extension KnowledgeNodeIcon on KnowledgeNode {
  IconData toIcon({required bool expanded}) => switch (isDirectory) {
    true => expanded ? Icons.folder_open_outlined : Icons.folder_outlined,
    false => switch (KnowledgeDocument.kindOf(relativePath)) {
      KnowledgeDocumentKind.markdown => Icons.article_outlined,
      KnowledgeDocumentKind.mermaid => Icons.account_tree_outlined,
      KnowledgeDocumentKind.svg => Icons.polyline_outlined,
      KnowledgeDocumentKind.image => Icons.image_outlined,
      KnowledgeDocumentKind.code => Icons.code,
      KnowledgeDocumentKind.unsupported => Icons.insert_drive_file_outlined,
    },
  };
}

extension KnowledgeSourcePresentation on KnowledgeSource {
  /// Qué hace «actualizar» con esta base.
  String toSyncTooltip(AppLocalizations t) => switch (this) {
    KnowledgeSource.git => t.knowledgeSyncGit,
    KnowledgeSource.local => t.knowledgeRescan,
  };

  String toLabel(AppLocalizations t) => switch (this) {
    KnowledgeSource.git => t.knowledgeSourceGit,
    KnowledgeSource.local => t.knowledgeSourceLocal,
  };
}
