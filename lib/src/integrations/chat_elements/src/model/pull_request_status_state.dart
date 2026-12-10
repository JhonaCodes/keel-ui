import 'package:keel_core/shared/collection_equality.dart';

import 'package:keel_ui/src/integrations/chat_elements/src/model/pull_request_live.dart';

/// The pull requests the chat cards show, by URL: the last answer from
/// `gh`, the last error, and which cards are open to show every check.
class PullRequestStatusState {
  const PullRequestStatusState({
    this.live = const {},
    this.errors = const {},
    this.expanded = const {},
  });

  final Map<String, PullRequestLive> live;
  final Map<String, String> errors;
  final Set<String> expanded;

  bool isExpanded(String url) => expanded.contains(url);

  PullRequestStatusState withLive(String url, PullRequestLive pull) =>
      copyWith(live: {...live, url: pull}, errors: {...errors}..remove(url));

  PullRequestStatusState withError(String url, String error) =>
      copyWith(errors: {...errors, url: error});

  PullRequestStatusState toggled(String url) => copyWith(
    expanded: expanded.contains(url)
        ? ({...expanded}..remove(url))
        : {...expanded, url},
  );

  PullRequestStatusState copyWith({
    Map<String, PullRequestLive>? live,
    Map<String, String>? errors,
    Set<String>? expanded,
  }) => PullRequestStatusState(
    live: live ?? this.live,
    errors: errors ?? this.errors,
    expanded: expanded ?? this.expanded,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PullRequestStatusState &&
          CollectionEquality.map(live, other.live) &&
          CollectionEquality.map(errors, other.errors) &&
          CollectionEquality.set(expanded, other.expanded);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(
      live.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(
      errors.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAllUnordered(expanded),
  );
}
