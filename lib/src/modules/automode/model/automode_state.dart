import 'package:keel_core/modules/automode/model/automode_ticket.dart';
import 'package:keel_core/modules/automode/model/automode_watcher.dart';
import 'package:keel_core/shared/collection_equality.dart';

/// Lo que el automode tiene en memoria: las escuchas, los tickets que
/// encontraron y el último error de cada escucha. Lo persistente vive en la
/// base local (AutomodeRepository); esto es el espejo que dibuja la UI.
class AutomodeState {
  const AutomodeState({
    this.watchers = const [],
    this.tickets = const [],
    this.errors = const {},
    this.polling = false,
    this.lastPollAt,
    this.sourceOptions = const [],
    this.labelOptions = const [],
    this.loadingOptions = false,
    this.optionsError = '',
  });

  final List<AutomodeWatcher> watchers;
  final List<AutomodeTicket> tickets;

  /// Por escucha: por qué falló la última lectura.
  final Map<String, String> errors;
  final bool polling;
  final DateTime? lastPollAt;

  /// Para el alta de una escucha: los proyectos de Linear o los repos de
  /// GitHub que existen, y los labels de lo elegido. Se leen de la fuente.
  final List<String> sourceOptions;
  final List<String> labelOptions;
  final bool loadingOptions;
  final String optionsError;

  AutomodeState copyWith({
    List<AutomodeWatcher>? watchers,
    List<AutomodeTicket>? tickets,
    Map<String, String>? errors,
    bool? polling,
    DateTime? lastPollAt,
    List<String>? sourceOptions,
    List<String>? labelOptions,
    bool? loadingOptions,
    String? optionsError,
  }) => AutomodeState(
    watchers: watchers ?? this.watchers,
    tickets: tickets ?? this.tickets,
    errors: errors ?? this.errors,
    polling: polling ?? this.polling,
    lastPollAt: lastPollAt ?? this.lastPollAt,
    sourceOptions: sourceOptions ?? this.sourceOptions,
    labelOptions: labelOptions ?? this.labelOptions,
    loadingOptions: loadingOptions ?? this.loadingOptions,
    optionsError: optionsError ?? this.optionsError,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AutomodeState &&
          CollectionEquality.list(watchers, other.watchers) &&
          CollectionEquality.list(tickets, other.tickets) &&
          errors.length == other.errors.length &&
          errors.entries.every(
            (entry) => other.errors[entry.key] == entry.value,
          ) &&
          polling == other.polling &&
          lastPollAt == other.lastPollAt &&
          CollectionEquality.list(sourceOptions, other.sourceOptions) &&
          CollectionEquality.list(labelOptions, other.labelOptions) &&
          loadingOptions == other.loadingOptions &&
          optionsError == other.optionsError;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(watchers),
    Object.hashAll(tickets),
    Object.hashAll(
      errors.entries.map((entry) => '${entry.key}=${entry.value}'),
    ),
    polling,
    lastPollAt,
    Object.hashAll(sourceOptions),
    Object.hashAll(labelOptions),
    loadingOptions,
    optionsError,
  );
}

/// Una escucha lista para dibujar: con el nombre de su proyecto, su filtro
/// en una línea, su error y sus tickets ya separados.
class AutomodeWatcherView {
  const AutomodeWatcherView({
    required this.watcher,
    required this.projectName,
    required this.filterLabel,
    required this.error,
    required this.waiting,
    required this.started,
  });

  final AutomodeWatcher watcher;
  final String projectName;

  /// «Linear · proyecto Connect · tags bug, ui» o «GitHub · org/repo».
  final String filterLabel;
  final String error;
  final List<AutomodeTicket> waiting;

  /// Los últimos arrancados, para volver a su conversación.
  final List<AutomodeTicket> started;
}
