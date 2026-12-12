import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/rea/model/rea_state.dart';

/// Los pasos del workflow `rea`, en orden, con su dependencia. Es el flujo
/// que el usuario puede editar en Procesos.
class ReaFlowView extends StatelessWidget {
  const ReaFlowView({super.key, required this.nodes});

  final List<ReaFlowNode> nodes;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
      key: const ValueKey('rea-flow'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CatalogGroupHeader(label: t.reaFlowTitle),
        if (nodes.isEmpty) CatalogDetailText(t.reaWorkflowMissing, soft: true),
        for (final (index, node) in nodes.indexed)
          _ReaFlowStep(position: index + 1, node: node),
      ],
    );
  }
}

class _ReaFlowStep extends StatelessWidget {
  const _ReaFlowStep({required this.position, required this.node});

  final int position;
  final ReaFlowNode node;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      key: ValueKey('rea-flow-${node.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '$position',
              style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        node.title,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (node.usesRea)
                      const CatalogPill(
                        label: 'keel-rea',
                        tone: CatalogTone.brass,
                      ),
                  ],
                ),
                CatalogDetailText(
                  node.dependsOn.isEmpty
                      ? t.reaFlowNoDependency
                      : t.reaFlowDependsOn(node.dependsOn.join(', ')),
                  soft: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
