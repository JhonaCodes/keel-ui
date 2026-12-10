import 'package:keel_ui/src/integrations/keel_api/keel_api.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_filter.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_group.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/approval_history_entry.dart';
import 'package:keel_ui/src/modules/keel_approvals/model/pending_approval.dart';

/// What waits for the owner on every machine, what was already decided, and
/// what the list shows of it.
///
/// Transient state of the screen, rebuilt from this machine's state and
/// keel-api's list: no `toJson` / `fromJson`.
class ApprovalsState {
  const ApprovalsState({
    this.pending = const <PendingApproval>[],
    this.history = const <ApprovalHistoryEntry>[],
    this.filter = ApprovalFilter.pending,
    this.isSignedIn = false,
    this.loading = false,
    this.failure,
    this.localError,
    this.answering = const <String>[],
    this.toast,
  });

  /// Every pending approval, this machine's first, each machine's newest
  /// first.
  final List<PendingApproval> pending;

  /// The ones no longer waiting, newest first.
  final List<ApprovalHistoryEntry> history;
  final ApprovalFilter filter;

  /// keel-api is reachable with the person's session: other machines'
  /// approvals and the history are read.
  final bool isSignedIn;
  final bool loading;

  /// The last call to keel-api that failed; what is on screen stays.
  final KeelApiFailure? failure;

  /// Why this machine did not take the last local answer.
  final String? localError;

  /// The approvals whose answer is on its way: their buttons are off.
  final List<String> answering;

  /// The newest approval that appeared, shown in the bottom-right notice
  /// until it is answered, dismissed or 15 s go by.
  final PendingApproval? toast;

  int get pendingCount => pending.length;

  /// The pending approvals [filter] keeps.
  List<PendingApproval> get visible =>
      pending.where((approval) => filter.keeps(approval.category)).toList();

  /// [visible], by machine: this machine first, then the others by name.
  List<ApprovalGroup> get groups {
    final byMachine = <(bool, String), List<PendingApproval>>{};
    for (final approval in visible) {
      byMachine
          .putIfAbsent((approval.isLocal, approval.machine), () => [])
          .add(approval);
    }
    final keys = byMachine.keys.toList()
      ..sort(
        (a, b) => switch ((a.$1, b.$1)) {
          (true, false) => -1,
          (false, true) => 1,
          _ => a.$2.compareTo(b.$2),
        },
      );
    return keys
        .map(
          (key) => ApprovalGroup(
            machine: key.$2,
            isLocal: key.$1,
            approvals: byMachine[key] ?? const [],
          ),
        )
        .toList(growable: false);
  }

  bool isAnswering(String id) => answering.contains(id);

  ApprovalsState copyWith({
    List<PendingApproval>? pending,
    List<ApprovalHistoryEntry>? history,
    ApprovalFilter? filter,
    bool? isSignedIn,
    bool? loading,
    KeelApiFailure? failure,
    bool clearFailure = false,
    String? localError,
    bool clearLocalError = false,
    List<String>? answering,
    PendingApproval? toast,
    bool clearToast = false,
  }) => ApprovalsState(
    pending: pending ?? this.pending,
    history: history ?? this.history,
    filter: filter ?? this.filter,
    isSignedIn: isSignedIn ?? this.isSignedIn,
    loading: loading ?? this.loading,
    failure: clearFailure ? null : (failure ?? this.failure),
    localError: clearLocalError ? null : (localError ?? this.localError),
    answering: answering ?? this.answering,
    toast: clearToast ? null : (toast ?? this.toast),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApprovalsState &&
          _same(pending, other.pending) &&
          _same(history, other.history) &&
          filter == other.filter &&
          isSignedIn == other.isSignedIn &&
          loading == other.loading &&
          failure == other.failure &&
          localError == other.localError &&
          _same(answering, other.answering) &&
          toast == other.toast;

  static bool _same<T>(List<T> a, List<T> b) =>
      a.length == b.length &&
      a.indexed.every((entry) => entry.$2 == b[entry.$1]);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(pending),
    Object.hashAll(history),
    filter,
    isSignedIn,
    loading,
    failure,
    localError,
    Object.hashAll(answering),
    toast,
  );
}
