import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/catalog_locks/model/catalog_lock.dart';
import 'package:keel_core/modules/secrets/model/secret.dart';
import 'package:keel_core/modules/secrets/service/secrets_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_list_viewmodel.dart';
import 'package:keel_ui/src/modules/catalog_locks/viewmodel/catalog_locks_viewmodel.dart';

class SecretsViewModel extends StoreMirrorViewModel<SecretsState> {
  SecretsViewModel() : super(SecretsStore.instance);

  Future<void> get ready => SecretsStore.instance.ready;

  /// La clave de la lista en [CatalogListService] y sus filtros.
  static const listKey = 'secrets';
  static const filterPending = 'pending';
  static const filterProviders = 'providers';

  /// Los proveedores LLM que corren por API con una clave propia: tienen su
  /// fila aunque el secret todavía no exista.
  List<AgentProvider> get _providers => [
    for (final provider in AgentProvider.values)
      if (provider.requiresApiKey) provider,
  ];

  /// Los proveedores que deja ver la búsqueda y el filtro de la lista.
  List<AgentProvider> get visibleProviders {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final provider in _providers)
        if (view.accepts(
          _providerSearchText(provider),
          tags: _providerTags(provider),
        ))
          provider,
    ];
  }

  /// Los demás secrets que deja ver la búsqueda y el filtro de la lista.
  List<Secret> get visibleSecrets {
    final view = CatalogListService.instance.notifier.viewOf(listKey);
    return [
      for (final secret in _otherSecrets)
        if (view.accepts(
          '${secret.name} ${secret.description}',
          tags: {if (secret.isPending) filterPending},
        ))
          secret,
    ];
  }

  int get visibleCount => visibleProviders.length + visibleSecrets.length;

  int get totalCount => _providers.length + _otherSecrets.length;

  /// Los que esperan un valor: secrets pendientes y claves de proveedor que
  /// faltan.
  int get pendingCount =>
      _providers.where((provider) => !isProviderReady(provider)).length +
      _otherSecrets.where((secret) => secret.isPending).length;

  /// El secret con la clave del proveedor, si ya existe.
  Secret? secretOf(AgentProvider provider) => data.secrets
      .where((secret) => secret.name == provider.secretName)
      .firstOrNull;

  /// Tiene la clave cargada: existe y no está pendiente.
  bool isProviderReady(AgentProvider provider) =>
      !(secretOf(provider)?.isPending ?? true);

  bool isLocked(String secretName) => CatalogLocksService.instance.notifier
      .isLocked(CatalogLockKind.secret, secretName);

  List<Secret> get _otherSecrets {
    final providerNames = {
      for (final provider in _providers) provider.secretName,
    };
    return [
      for (final secret in data.secrets)
        if (!providerNames.contains(secret.name)) secret,
    ];
  }

  Set<String> _providerTags(AgentProvider provider) => {
    filterProviders,
    if (!isProviderReady(provider)) filterPending,
  };

  String _providerSearchText(AgentProvider provider) => [
    provider.secretName ?? '',
    provider.label,
    secretOf(provider)?.description ?? '',
  ].join(' ');

  Map<String, String> valuesFor(List<String> names) =>
      SecretsStore.instance.valuesFor(names);

  Future<String?> resolveValue(String? name) =>
      SecretsStore.instance.resolveValue(name);

  List<String> pendingOf(List<String> names) =>
      SecretsStore.instance.pendingOf(names);

  List<String> missingOf(List<String> names) =>
      SecretsStore.instance.missingOf(names);

  String? createSecret({
    required String name,
    required String description,
    required String value,
  }) => SecretsStore.instance.createSecret(
    name: name,
    description: description,
    value: value,
  );

  String requestSecret({
    required String name,
    required String why,
    String? requestedByProfileId,
  }) => SecretsStore.instance.requestSecret(
    name: name,
    why: why,
    requestedByProfileId: requestedByProfileId,
  );

  String? updateSecret(
    String id, {
    required String name,
    required String description,
    required String value,
  }) => SecretsStore.instance.updateSecret(
    id,
    name: name,
    description: description,
    value: value,
  );

  void deleteSecret(String id) => SecretsStore.instance.deleteSecret(id);
}

mixin SecretsService {
  static final ReactiveNotifier<SecretsViewModel> instance =
      ReactiveNotifier<SecretsViewModel>(() => SecretsViewModel());
}
