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
    this.reviews = const {},
    this.polling = false,
    this.lastPollAt,
    this.sourceOptions = const [],
    this.labelOptions = const [],
    this.loadingOptions = false,
    this.optionsError = '',
    this.stateOptions = const [],
    this.maxParallel = 1,
    this.editingWatcherId = '',
  });

  final List<AutomodeWatcher> watchers;
  final List<AutomodeTicket> tickets;

  /// Por escucha: por qué falló la última lectura.
  final Map<String, String> errors;
  final Map<String, String> reviews;
  final bool polling;
  final DateTime? lastPollAt;

  /// Para el alta de una escucha: los proyectos de Linear o los repos de
  /// GitHub que existen, y los labels de lo elegido. Se leen de la fuente.
  final List<String> sourceOptions;
  final List<String> labelOptions;
  final bool loadingOptions;
  final String optionsError;

  /// Los estados del equipo de Linear elegido, para filtrar la escucha.
  final List<String> stateOptions;

  /// Cuántos tickets se trabajan a la vez; lo que excede espera en la cola.
  final int maxParallel;

  /// La escucha que se está editando en su lugar; vacío si ninguna.
  final String editingWatcherId;

  AutomodeState copyWith({
    List<AutomodeWatcher>? watchers,
    List<AutomodeTicket>? tickets,
    Map<String, String>? errors,
    Map<String, String>? reviews,
    bool? polling,
    DateTime? lastPollAt,
    List<String>? sourceOptions,
    List<String>? labelOptions,
    bool? loadingOptions,
    String? optionsError,
    List<String>? stateOptions,
    int? maxParallel,
    String? editingWatcherId,
  }) => AutomodeState(
    watchers: watchers ?? this.watchers,
    tickets: tickets ?? this.tickets,
    errors: errors ?? this.errors,
    reviews: reviews ?? this.reviews,
    polling: polling ?? this.polling,
    lastPollAt: lastPollAt ?? this.lastPollAt,
    sourceOptions: sourceOptions ?? this.sourceOptions,
    labelOptions: labelOptions ?? this.labelOptions,
    loadingOptions: loadingOptions ?? this.loadingOptions,
    optionsError: optionsError ?? this.optionsError,
    stateOptions: stateOptions ?? this.stateOptions,
    maxParallel: maxParallel ?? this.maxParallel,
    editingWatcherId: editingWatcherId ?? this.editingWatcherId,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AutomodeState &&
          CollectionEquality.list(watchers, other.watchers) &&
          CollectionEquality.list(tickets, other.tickets) &&
          reviews.length == other.reviews.length &&
          reviews.entries.every((e) => other.reviews[e.key] == e.value) &&
          errors.length == other.errors.length &&
          errors.entries.every(
            (entry) => other.errors[entry.key] == entry.value,
          ) &&
          polling == other.polling &&
          lastPollAt == other.lastPollAt &&
          CollectionEquality.list(sourceOptions, other.sourceOptions) &&
          CollectionEquality.list(labelOptions, other.labelOptions) &&
          loadingOptions == other.loadingOptions &&
          optionsError == other.optionsError &&
          CollectionEquality.list(stateOptions, other.stateOptions) &&
          maxParallel == other.maxParallel &&
          editingWatcherId == other.editingWatcherId;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(
      reviews.entries.map((e) => Object.hash(e.key, e.value)),
    ),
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
    Object.hashAll(stateOptions),
    maxParallel,
    editingWatcherId,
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
    required this.queued,
    required this.working,
    required this.stopped,
    required this.started,
  });

  final AutomodeWatcher watcher;
  final String projectName;

  /// «Linear · proyecto Connect · tags bug, ui» o «GitHub · org/repo».
  final String filterLabel;
  final String error;
  final List<AutomodeTicket> waiting;

  /// En cola, en el orden en que van a arrancar.
  final List<AutomodeTicket> queued;

  /// Los que se están trabajando ahora.
  final List<AutomodeTicket> working;

  /// Los que pararon (cancelados o caídos) sin que se detectara un PR.
  final List<AutomodeTicket> stopped;

  /// Los últimos terminados, para volver a su conversación.
  final List<AutomodeTicket> started;
}
