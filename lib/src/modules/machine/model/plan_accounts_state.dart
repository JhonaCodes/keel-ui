import 'dart:math';

import 'package:keel_core/integrations/plan_usage/plan_usage.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_digest.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_line.dart';
import 'package:keel_ui/src/modules/machine/model/plan_usage_meter_line.dart';

/// Las cuentas de Claude, Codex y OpenRouter de esta máquina, cuánto lleva
/// gastado cada una y con cuál corre los turnos cada proveedor.
class PlanAccountsState {
  const PlanAccountsState({
    this.usage = const [],
    this.active = const {},
    this.loaded = false,
    this.busyAccount,
    this.notice = '',
    this.collapsed = const {},
    this.lastGood = const {},
    this.readAt = const {},
    this.readFailed = false,
  });

  /// Una entrada por cuenta, agrupadas por proveedor en el orden de
  /// [PlanProvider]. Una cuenta que falla trae su motivo adentro.
  final List<PlanUsage> usage;

  /// La cuenta con la que corre los turnos cada proveedor, por nombre. Un
  /// proveedor que no figura usa la suya por defecto.
  final Map<PlanProvider, String> active;

  /// Si ya hubo una primera lectura.
  final bool loaded;

  /// `proveedor/nombre` de la cuenta con una acción en curso.
  final String? busyAccount;

  /// El resultado de la última acción, para quien la pidió.
  final String notice;

  /// Los proveedores plegados en el riel: ahí queda solo su nombre.
  /// Desplegado, que es lo normal, se ven todas sus cuentas.
  final Set<PlanProvider> collapsed;

  /// La última lectura buena de cada cuenta. Cuando la siguiente falla, el
  /// uso de planes del sidebar sigue mostrando estos números —marcados como
  /// viejos— en vez de quedarse sin nada; Máquina sigue mostrando el error.
  final Map<PlanAccount, PlanUsage> lastGood;

  /// Cuándo se leyó bien cada cuenta por última vez.
  final Map<PlanAccount, DateTime> readAt;

  /// La última vuelta de lectura falló entera: todo lo que se ve es viejo.
  final bool readFailed;

  bool isActive(PlanAccount account) =>
      account.provider.hasAccounts &&
      (active[account.provider] ?? PlanAccount.defaultName) == account.name;

  bool isBusy(PlanAccount account) =>
      busyAccount == '${account.provider.name}/${account.name}';

  /// Las cuentas de [provider], o vacío si su CLI no está instalado.
  List<PlanUsage> accountsOf(PlanProvider provider) {
    final accounts = [
      for (final u in usage)
        if (u.account.provider == provider) u,
    ];
    final installed = accounts.any(
      (u) => u.problem != PlanUsageProblem.notInstalled,
    );
    return installed ? accounts : const [];
  }

  /// Lo que muestra el riel, por proveedor: todas sus cuentas con la en uso
  /// primero, o ninguna si está plegado. Igual para todos, tengan una cuenta
  /// o varias: plegar siempre hace lo mismo.
  ///
  /// Solo las cuentas con consumo que mostrar. Una sin sesión, o cuya lectura
  /// falló, no dice nada en el riel: se ve y se arregla en Máquina. Un
  /// proveedor sin ninguna así no aparece.
  List<({PlanProvider provider, bool expanded, List<PlanUsage> accounts})>
  get rail => [
    for (final provider in PlanProvider.values)
      if ([
            for (final u in accountsOf(provider))
              if (u.ok) u,
          ]
          case final accounts when accounts.isNotEmpty)
        (
          provider: provider,
          expanded: !collapsed.contains(provider),
          accounts: collapsed.contains(provider)
              ? const []
              : [
                  ...accounts.where((u) => isActive(u.account)),
                  ...accounts.where((u) => !isActive(u.account)),
                ],
        ),
  ];

  /// Lo que muestra el bloque «Uso de planes» del sidebar.
  ///
  /// Una cuenta entra si tiene números: los de ahora o, si la lectura de
  /// ahora falló, los de la última buena marcados como viejos. Una sin
  /// sesión, o que nunca se leyó bien, no dice nada acá: se ve y se arregla
  /// en Máquina. La desplegada es la primera cuenta en uso, en el orden de
  /// los proveedores.
  PlanUsageDigest get sidebarDigest {
    final lines = [
      for (final provider in PlanProvider.values)
        for (final u in [
          ...accountsOf(provider).where((u) => isActive(u.account)),
          ...accountsOf(provider).where((u) => !isActive(u.account)),
        ])
          if (_sidebarUsageOf(u) case final shown?)
            _sidebarLineOf(
              shown,
              inUse: isActive(u.account),
              stale: readFailed || !u.ok,
              readAt: readAt[u.account],
            ),
    ];
    final featured =
        lines.where((line) => line.inUse).firstOrNull ?? lines.firstOrNull;
    return PlanUsageDigest(
      isReading: !loaded,
      featured: featured,
      folded: [
        for (final line in lines)
          if (!identical(line, featured)) line,
      ],
    );
  }

  /// Los números que el sidebar muestra de [usage]: los de ahora si se
  /// leyeron bien; los de la última lectura buena si esta falló; ninguno si
  /// la cuenta no tiene sesión o no tiene límites, porque ahí un número viejo
  /// diría algo que ya no es cierto.
  PlanUsage? _sidebarUsageOf(PlanUsage usage) => switch (usage) {
    PlanUsage(ok: true) => usage,
    PlanUsage(problem: PlanUsageProblem.failed) => lastGood[usage.account],
    PlanUsage() => null,
  };

  /// Qué medidores dice el bloque: sesión y semana de los CLI, créditos de
  /// OpenRouter.
  static List<PlanMeterKind> _sidebarKinds(PlanProvider provider) =>
      switch (provider) {
        .claude || .codex => const [.session, .weekly],
        .openRouter => const [.credits],
      };

  /// Una cuenta ya resuelta para el bloque.
  static PlanUsageLine _sidebarLineOf(
    PlanUsage usage, {
    required bool inUse,
    required bool stale,
    DateTime? readAt,
  }) {
    final account = usage.account;
    final meters = [
      for (final kind in _sidebarKinds(account.provider))
        if (usage.meter(kind) case final meter)
          PlanUsageMeterLine(
            kind: kind,
            percent: meter?.percent,
            ratio: ((meter?.percent ?? 0) / 100).clamp(0, 1).toDouble(),
            level: PlanUsageLevel.of(meter?.percent),
            resetsAt: meter?.resetsAt,
          ),
    ];
    final resetTimes = [for (final meter in meters) ?meter.resetsAt];
    final credits = usage.meter(.credits);
    final spentUsed = credits?.used;
    final spentLimit = credits?.limit;
    final hasSpent = spentUsed != null && spentLimit != null;
    final session = usage.meter(.session);
    final fullUntil = (session?.percent ?? 0) >= 100 ? session?.resetsAt : null;
    return PlanUsageLine(
      provider: account.provider,
      accountName: account.provider.hasAccounts && !account.isDefault
          ? account.name
          : null,
      inUse: inUse,
      stale: stale,
      readAt: readAt,
      meters: meters,
      worstLevel: PlanUsageLevel.of(
        meters.fold<double>(0, (peak, meter) => max(peak, meter.percent ?? 0)),
      ),
      footnote: switch ((resetTimes.isNotEmpty, hasSpent)) {
        (true, _) => .resets,
        (false, true) => .spent,
        (false, false) => .none,
      },
      foldedDetail: switch ((fullUntil != null, hasSpent)) {
        (true, _) => .fullUntil,
        (false, true) => .spent,
        (false, false) => .none,
      },
      resetTimes: resetTimes,
      fullUntil: fullUntil,
      spentUsed: spentUsed,
      spentLimit: spentLimit,
    );
  }

  PlanAccountsState copyWith({
    List<PlanUsage>? usage,
    Map<PlanProvider, String>? active,
    bool? loaded,
    String? busyAccount,
    bool clearBusy = false,
    String? notice,
    Set<PlanProvider>? collapsed,
    Map<PlanAccount, PlanUsage>? lastGood,
    Map<PlanAccount, DateTime>? readAt,
    bool? readFailed,
  }) => PlanAccountsState(
    usage: usage ?? this.usage,
    active: active ?? this.active,
    loaded: loaded ?? this.loaded,
    busyAccount: clearBusy ? null : busyAccount ?? this.busyAccount,
    notice: notice ?? this.notice,
    collapsed: collapsed ?? this.collapsed,
    lastGood: lastGood ?? this.lastGood,
    readAt: readAt ?? this.readAt,
    readFailed: readFailed ?? this.readFailed,
  );

  Map<String, Object?> toJson() => {
    'usage': [for (final u in usage) u.toJson()],
    'active': {for (final e in active.entries) e.key.name: e.value},
    'loaded': loaded,
    'busyAccount': busyAccount,
    'notice': notice,
    'collapsed': [for (final provider in collapsed) provider.name],
    'lastGood': [for (final u in lastGood.values) u.toJson()],
    'readAt': [
      for (final MapEntry(:key, :value) in readAt.entries)
        {'account': key.toJson(), 'at': value.toIso8601String()},
    ],
    'readFailed': readFailed,
  };

  factory PlanAccountsState.fromJson(Map<String, Object?> json) =>
      PlanAccountsState(
        usage: [
          for (final u in json['usage'] as List? ?? const [])
            PlanUsage.fromJson((u as Map).cast<String, Object?>()),
        ],
        active: {
          for (final MapEntry(:key, :value)
              in ((json['active'] as Map?) ?? const {}).entries)
            ?PlanProvider.values.asNameMap()[key]: '$value',
        },
        loaded: json['loaded'] as bool? ?? false,
        busyAccount: json['busyAccount'] as String?,
        notice: json['notice'] as String? ?? '',
        collapsed: {
          for (final name in json['collapsed'] as List? ?? const [])
            ?PlanProvider.values.asNameMap()['$name'],
        },
        lastGood: {
          for (final usage in [
            for (final u in json['lastGood'] as List? ?? const [])
              PlanUsage.fromJson((u as Map).cast<String, Object?>()),
          ])
            usage.account: usage,
        },
        readAt: {
          for (final read in [
            for (final entry in json['readAt'] as List? ?? const [])
              (entry as Map).cast<String, Object?>(),
          ])
            PlanAccount.fromJson(
              ((read['account'] as Map?) ?? const {}).cast<String, Object?>(),
            ): ?DateTime.tryParse(
              '${read['at']}',
            ),
        },
        readFailed: json['readFailed'] as bool? ?? false,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanAccountsState &&
          identical(usage, other.usage) &&
          identical(active, other.active) &&
          loaded == other.loaded &&
          busyAccount == other.busyAccount &&
          notice == other.notice &&
          identical(collapsed, other.collapsed) &&
          identical(lastGood, other.lastGood) &&
          identical(readAt, other.readAt) &&
          readFailed == other.readFailed;

  @override
  int get hashCode => Object.hash(
    usage.length,
    active.length,
    loaded,
    busyAccount,
    notice,
    collapsed.length,
    lastGood.length,
    readAt.length,
    readFailed,
  );

  @override
  String toString() =>
      'PlanAccountsState(${usage.length} accounts, loaded: $loaded)';
}
