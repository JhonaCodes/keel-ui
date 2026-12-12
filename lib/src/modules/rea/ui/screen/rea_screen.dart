import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/rea/model/rea_state.dart';
import 'package:keel_ui/src/modules/rea/ui/view/rea_flow_view.dart';
import 'package:keel_ui/src/modules/rea/ui/view/rea_status_view.dart';
import 'package:keel_ui/src/modules/rea/ui/view/rea_tools_view.dart';
import 'package:keel_ui/src/modules/rea/viewmodel/rea_viewmodel.dart';

/// La sección «Rea» del rail: cómo Keel prueba que una implementación es
/// fiel a lo propuesto. Muestra el estado, el flujo del workflow `rea` y
/// cada tool de `keel-rea` con su uso.
class ReaScreen extends StatelessWidget {
  const ReaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<ReaViewModel, ReaState>(
      viewmodel: ReaService.instance.notifier,
      build: (state, viewmodel, keep) => Material(
        color: AppColors.panel,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          children: [
            Text(
              t.reaTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.reaIntro,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 16),
            ReaStatusView(
              serverRunning: state.serverRunning,
              workflowSeeded: state.workflowSeeded,
              availableCount: viewmodel.availableCount,
              pendingCount: viewmodel.pendingCount,
            ),
            const SizedBox(height: 20),
            ReaFlowView(nodes: state.workflowNodes),
            const SizedBox(height: 20),
            ReaToolsView(
              available: viewmodel.availableTools,
              pending: viewmodel.pendingTools,
            ),
          ],
        ),
      ),
    );
  }
}
