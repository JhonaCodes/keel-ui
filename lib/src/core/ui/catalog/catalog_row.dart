import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';

/// Una fila de una lista de catálogo: chevrón, nombre, una línea de datos y
/// las acciones al frente; con [body], un clic la expande (una abierta a la
/// vez por lista). Sin [body] es una fila fija, sin chevrón.
class CatalogRow extends StatefulWidget {
  const CatalogRow({
    super.key,
    required this.listKey,
    required this.id,
    required this.name,
    required this.meta,
    this.leading,
    this.tag,
    this.actions = const [],
    this.body,
  });

  final String listKey;
  final String id;
  final String name;

  /// La línea de datos, ya escrita. Un [TextSpan] para poder resaltar una
  /// parte («e2e», «sin uso», un error).
  final InlineSpan meta;

  /// Un punto de estado o un ícono antes del nombre.
  final Widget? leading;

  /// Una pastilla después del nombre («global», «pendiente»).
  final Widget? tag;
  final List<Widget> actions;
  final Widget? body;

  @override
  State<CatalogRow> createState() => _CatalogRowState();
}

class _CatalogRowState extends State<CatalogRow> {
  /// Solo presentación: las acciones se atenúan hasta que el mouse pasa.
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<CatalogListViewModel, CatalogListsState>(
      viewmodel: CatalogListService.instance.notifier,
      build: (state, viewmodel, keep) {
        final body = widget.body;
        final open =
            body != null && state.viewOf(widget.listKey).openId == widget.id;
        return Container(
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: open ? AppColors.panel : null,
            border: Border.all(
              color: open ? AppColors.rule : Colors.transparent,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              MouseRegion(
                onEnter: (_) => setState(() => _hover = true),
                onExit: (_) => setState(() => _hover = false),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: body == null
                      ? null
                      : () => viewmodel.toggleOpen(widget.listKey, widget.id),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
                    child: Row(
                      spacing: 10,
                      children: [
                        SizedBox(
                          width: 16,
                          child: body == null
                              ? null
                              : AnimatedRotation(
                                  turns: open ? 0.25 : 0,
                                  duration: const Duration(milliseconds: 150),
                                  child: Icon(
                                    Icons.chevron_right,
                                    size: 16,
                                    color: open
                                        ? AppColors.brass
                                        : AppColors.inkFaint,
                                  ),
                                ),
                        ),
                        Expanded(
                          child: _CatalogRowTitle(
                            name: widget.name,
                            meta: widget.meta,
                            leading: widget.leading,
                            tag: widget.tag,
                          ),
                        ),
                        AnimatedOpacity(
                          opacity: _hover || open ? 1 : 0.55,
                          duration: const Duration(milliseconds: 120),
                          child: Row(
                            mainAxisSize: .min,
                            spacing: 2,
                            children: widget.actions,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (open)
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 2, 14, 14),
                  child: body,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CatalogRowTitle extends StatelessWidget {
  const _CatalogRowTitle({
    required this.name,
    required this.meta,
    this.leading,
    this.tag,
  });

  final String name;
  final InlineSpan meta;
  final Widget? leading;
  final Widget? tag;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      Row(
        spacing: 8,
        children: [
          ?leading,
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
          ?tag,
        ],
      ),
      const SizedBox(height: 2),
      Text.rich(
        meta,
        maxLines: 1,
        overflow: .ellipsis,
        style: const TextStyle(
          fontSize: 11.5,
          color: AppColors.inkSoft,
          fontWeight: AppWeights.secondary,
        ),
      ),
    ],
  );
}
