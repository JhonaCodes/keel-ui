import 'package:flutter/material.dart';

import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/secrets/ui/screen/secret_form_screen.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/secret_delete_dialog.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

/// La clave de un proveedor LLM que corre por API, en una línea fija: si
/// está cargada y de qué proveedor es. Tiene fila aunque el secret no exista
/// todavía: lo que falta es justamente lo que hay que ver. El valor no se
/// muestra nunca ni vuelve al formulario.
class ProviderSecretTile extends StatelessWidget {
  const ProviderSecretTile({super.key, required this.provider});

  final AgentProvider provider;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final viewmodel = SecretsService.instance.notifier;
    final secretName = provider.secretName ?? '';
    final secret = viewmodel.secretOf(provider);
    final ready = viewmodel.isProviderReady(provider);
    final locked = viewmodel.isLocked(secretName);
    return CatalogRow(
      listKey: SecretsViewModel.listKey,
      id: secretName,
      name: secretName,
      tag: ready ? null : CatalogPill(label: t.secretsPending, tone: .brass),
      meta: TextSpan(
        children: [
          if (ready) ...[
            TextSpan(text: t.secretsLoaded, style: CatalogMetaStyle.ok),
            const TextSpan(text: ' · '),
          ],
          TextSpan(text: provider.label),
        ],
      ),
      actions: [
        if (!ready)
          CatalogTextAction(
            label: t.secretsLoadValue,
            primary: true,
            onPressed: locked
                ? null
                : () => openSecretFormScreen(
                    context,
                    initial: secret,
                    suggestedName: secretName,
                  ),
          ),
        if (secret != null)
          CatalogLockButton(
            kind: CatalogLockKind.secret,
            name: secretName,
            size: 16,
            compact: true,
          ),
        if (ready)
          CatalogIconAction(
            icon: Icons.edit_outlined,
            tooltip: t.buttonEdit,
            onPressed: locked
                ? null
                : () => openSecretFormScreen(
                    context,
                    initial: secret,
                    suggestedName: secretName,
                  ),
          ),
        ?switch (secret) {
          final existing? => CatalogIconAction(
            icon: Icons.delete_outline,
            tooltip: t.buttonDelete,
            danger: true,
            onPressed: locked
                ? null
                : () => confirmDeleteSecret(context, existing),
          ),
          null => null,
        },
      ],
    );
  }
}
