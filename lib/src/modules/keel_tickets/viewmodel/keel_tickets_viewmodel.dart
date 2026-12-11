import 'package:reactive_notifier/reactive_notifier.dart';
import 'package:result_controller/result_controller.dart';

import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_remote/model/desktop_node_state.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/desktop_node_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_ticket_launch.dart';
import 'package:keel_ui/src/modules/keel_tickets/model/keel_tickets_state.dart';
import 'package:keel_ui/src/modules/keel_tickets/repository/keel_tickets_repository.dart';

/// «Por hacer»: the tickets waiting in keel-api, launching one on this PC's
/// node for Keel AI to work, and skipping one.
///
/// A launch names this PC's node and leaves `workflow` out, so Keel AI picks
/// it after reading the ticket. While this PC is not connected as a node
/// nothing is launched: the task would wait for a node that is not here.
class KeelTicketsViewModel extends ViewModel<KeelTicketsState> {
  KeelTicketsViewModel() : super(const KeelTicketsState());

  static const _sources = ['keelAccount', 'desktopNode'];

  KeelTicketsRepository get _repository => const KeelTicketsRepository();
  KeelAccountViewModel get _account => KeelAccountService.instance.notifier;
  DesktopNodeViewModel get _node => DesktopNodeService.instance.notifier;

  /// The note typed for each ticket, sent with its launch.
  final Map<String, String> _notes = {};

  /// Bumped by every read and sign-out: an older answer never lands.
  int _generation = 0;

  @override
  void init() => updateSilently(_withContext(data));

  @override
  Future<void> setupListeners({
    List<String> currentListeners = const [],
  }) async {
    _account.addListener(_syncContext);
    _node.addListener(_syncContext);
    await super.setupListeners(currentListeners: _sources);
  }

  @override
  Future<void> removeListeners({
    List<String> currentListeners = const [],
  }) async {
    _account.removeListener(_syncContext);
    _node.removeListener(_syncContext);
    await super.removeListeners(currentListeners: _sources);
  }

  /// Reads the waiting tickets again, of the project shown. The ones on
  /// screen stay while it reads.
  Future<void> refresh() async {
    final generation = ++_generation;
    if (!data.isSignedIn) return;
    final project = data.project;
    transformState((state) => state.copyWith(loading: true));
    final result = await _repository.pending(project: project);
    if (generation != _generation || isDisposed) return;
    switch (result) {
      case Ok(data: final tickets):
        transformState(
          (state) => state.copyWith(
            tickets: tickets,
            projects: switch (project) {
              null => _projectsOf(tickets),
              _ => null,
            },
            loading: false,
            clearFailure: true,
          ),
        );
      case Err(:final error):
        transformState(
          (state) => state.copyWith(loading: false, failure: error),
        );
    }
  }

  /// Shows only [project]'s tickets; null shows every project.
  Future<void> filterBy(String? project) async {
    if (project == data.project) return;
    transformState(
      (state) =>
          state.copyWith(project: project, clearProject: project == null),
    );
    await refresh();
  }

  String noteOf(String id) => _notes[id] ?? '';

  /// Keeps what was typed for [id].
  void editNote(String id, String note) => _notes[id] = note;

  /// Launches ticket [id] on this PC's node, to be implemented, with the
  /// note typed for it. The ticket stays on screen, `queued`, with its task.
  Future<void> launch(String id) async {
    final nodeId = data.nodeId;
    if (nodeId == null) {
      transformState(
        (state) => state.copyWith(
          failure: const KeelApiFailure(kind: KeelApiFailureKind.noOnlineNode),
        ),
      );
      return;
    }
    if (data.isWorking(id)) return;
    _startWork(id);
    final result = await _repository.queue(
      id,
      KeelTicketLaunch(nodeId: nodeId, note: _notes[id]),
    );
    if (isDisposed) return;
    switch (result) {
      case Ok(data: final ticket):
        _notes.remove(id);
        transformState(
          (state) => state.copyWith(
            tickets: <KeelTicket>[
              for (final existing in state.tickets)
                switch (existing.id) {
                  final same when same == id => ticket,
                  _ => existing,
                },
            ],
            working: _without(state.working, id),
            clearFailure: true,
          ),
        );
      case Err(:final error):
        _failWork(id, error);
    }
  }

  /// Skips ticket [id]: it leaves the list.
  Future<void> skip(String id) async {
    if (data.isWorking(id)) return;
    _startWork(id);
    final result = await _repository.skip(id);
    if (isDisposed) return;
    switch (result) {
      case Ok():
        _notes.remove(id);
        transformState(
          (state) => state.copyWith(
            tickets: state.tickets
                .where((ticket) => ticket.id != id)
                .toList(growable: false),
            working: _without(state.working, id),
            clearFailure: true,
          ),
        );
      case Err(:final error):
        _failWork(id, error);
    }
  }

  void _startWork(String id) => transformState(
    (state) => state.copyWith(working: <String>[...state.working, id]),
  );

  void _failWork(String id, KeelApiFailure error) => transformState(
    (state) =>
        state.copyWith(working: _without(state.working, id), failure: error),
  );

  static List<String> _without(List<String> ids, String id) =>
      ids.where((existing) => existing != id).toList(growable: false);

  static List<String> _projectsOf(List<KeelTicket> tickets) =>
      (tickets
              .map((ticket) => ticket.project)
              .where((project) => project.isNotEmpty)
              .toSet()
              .toList()
            ..sort())
          .toList(growable: false);

  /// Follows the session and this PC's node. Signing out forgets what the
  /// account showed.
  void _syncContext() {
    final next = _withContext(data);
    if (next.isSignedIn == data.isSignedIn && next.nodeId == data.nodeId) {
      return;
    }
    if (!next.isSignedIn) {
      _generation++;
      _notes.clear();
      updateState(KeelTicketsState(nodeId: next.nodeId));
      return;
    }
    updateState(next);
  }

  KeelTicketsState _withContext(KeelTicketsState state) {
    final nodeId = switch (_node.data) {
      DesktopNodeState(isOn: true, :final nodeId) when nodeId.isNotEmpty =>
        nodeId,
      _ => null,
    };
    return state.copyWith(
      isSignedIn: _account.data.isSignedIn,
      nodeId: nodeId,
      clearNodeId: nodeId == null,
    );
  }
}

mixin KeelTicketsService {
  static final ReactiveNotifier<KeelTicketsViewModel> instance =
      ReactiveNotifier<KeelTicketsViewModel>(KeelTicketsViewModel.new);
}
