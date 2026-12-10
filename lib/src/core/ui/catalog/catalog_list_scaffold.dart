import 'package:flutter/material.dart';
import 'package:keel_ui/src/shared/num_extension.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';

/// Un filtro de la fila de fichas de una lista: su id (la etiqueta que llevan
/// los elementos que lo cumplen) y su texto.
class CatalogFilter {
  const CatalogFilter(this.id, this.label);

  final String id;
  final String label;
}

/// La pantalla de una lista de catálogo: encabezado con título y acciones,
/// buscador, fichas de filtro con el conteo y la lista. La búsqueda, el filtro
/// y la fila abierta viven en [CatalogListService] bajo [listKey]; el
/// ViewModel del módulo los lee para armar lo que se ve en [child].
class CatalogListScaffold extends StatelessWidget {
  const CatalogListScaffold({
    super.key,
    required this.listKey,
    required this.title,
    required this.searchHint,
    required this.countLabel,
    required this.child,
    this.actions = const [],
    this.filters = const [],
  });

  final String listKey;
  final String title;
  final String searchHint;

  /// «8 workflows», «3 de 8»: ya escrito por el ViewModel.
  final String countLabel;
  final List<Widget> actions;

  /// El primero es el que deja pasar todo; su id es [CatalogListView.all].
  final List<CatalogFilter> filters;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: .w600),
        ),
        actions: [...actions, const SizedBox(width: 8)],
        shape: const Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      body: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                _CatalogSearchField(listKey: listKey, hint: searchHint),
                _CatalogFilterRow(
                  listKey: listKey,
                  filters: filters,
                  countLabel: countLabel,
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _CatalogSearchField extends StatelessWidget {
  const _CatalogSearchField({required this.listKey, required this.hint});

  final String listKey;
  final String hint;

  @override
  Widget build(BuildContext context) => TextField(
    onChanged: (value) =>
        CatalogListService.instance.notifier.setQuery(listKey, value),
    style: const TextStyle(fontSize: 13),
    decoration: InputDecoration(
      isDense: true,
      hintText: hint,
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

class _CatalogFilterRow extends StatelessWidget {
  const _CatalogFilterRow({
    required this.listKey,
    required this.filters,
    required this.countLabel,
  });

  final String listKey;
  final List<CatalogFilter> filters;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (state, viewmodel, keep) {
        final current = state.viewOf(listKey).filter;
        return Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...filters.map(
                    (filter) => CatalogFilterChip(
                      label: filter.label,
                      selected: filter.id == current,
                      onTap: () => viewmodel.setFilter(listKey, filter.id),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              countLabel,
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
            ),
          ],
        );
      },
    );
  }
}

/// Una ficha redonda de filtro: borde latón cuando está elegida.
class CatalogFilterChip extends StatelessWidget {
  const CatalogFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: AppRadius.control.smoothBorder(),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: ShapeDecoration(
        color: selected ? AppColors.raise : null,
        shape: AppRadius.control.smoothBorder(
          side: BorderSide(color: selected ? AppColors.brass : AppColors.rule),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? AppColors.ink : AppColors.inkSoft,
        ),
      ),
    ),
  );
}
