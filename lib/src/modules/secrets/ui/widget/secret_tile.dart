import 'package:flutter/material.dart';

import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/secrets/model/secret.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/widget/catalog_lock_button.dart';
import 'package:keel_ui/src/modules/secrets/ui/screen/secret_form_screen.dart';
import 'package:keel_ui/src/modules/secrets/ui/widget/secret_delete_dialog.dart';
import 'package:keel_ui/src/modules/secrets/viewmodel/secrets_viewmodel.dart';

/// Un secret en la lista, en una línea fija: si está cargado y para qué se
/// usa. No se expande —un secret no tiene más que mostrar— y el valor no
/// aparece nunca, ni enmascarado. Uno pendiente lleva su pastilla y
/// «Cargar valor» como acción principal.
class SecretTile extends StatelessWidget {
  const SecretTile({super.key, required this.secret});

  final Secret secret;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locked = SecretsService.instance.notifier.isLocked(secret.name);
    return CatalogRow(
      listKey: SecretsViewModel.listKey,
      id: secret.id,
      name: secret.name,
      tag: secret.isPending
          ? CatalogPill(label: t.secretsPending, tone: .brass)
          : null,
      meta: switch (secret.isPending) {
        true => TextSpan(
          text: secret.description.isEmpty
              ? t.secretsPendingHint
              : secret.description,
        ),
        false => TextSpan(
          children: [
            TextSpan(text: t.secretsLoaded, style: CatalogMetaStyle.ok),
            if (secret.description.isNotEmpty) ...[
              const TextSpan(text: ' · '),
              TextSpan(text: secret.description),
            ],
          ],
        ),
      },
      actions: [
        if (secret.isPending)
          CatalogTextAction(
            label: t.secretsLoadValue,
            primary: true,
            onPressed: locked
                ? null
                : () => openSecretFormScreen(context, initial: secret),
          ),
        CatalogLockButton(
          kind: CatalogLockKind.secret,
          name: secret.name,
          size: 16,
          compact: true,
        ),
        if (!secret.isPending)
          CatalogIconAction(
            icon: Icons.edit_outlined,
            tooltip: t.buttonEdit,
            onPressed: locked
                ? null
                : () => openSecretFormScreen(context, initial: secret),
          ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: locked ? null : () => confirmDeleteSecret(context, secret),
        ),
      ],
    );
  }
}
