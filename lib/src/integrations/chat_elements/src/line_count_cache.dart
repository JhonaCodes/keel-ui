import 'dart:async';

import 'package:keel_core/modules/agents/model/line_diff.dart';
import 'package:keel_core/shared/shared.dart';

typedef LineCounts = ({int added, int removed});

/// Lines added and removed for each before/after pair a thread shows.
///
/// The exact count is a line diff (an n×m table, ~14 ms for a 1,400-line
/// file). Opening a thread asked for every changed file of every step at
/// once, inside `build`, on the UI isolate — that was the freeze on the
/// first open. Now the UI gets an O(n) estimate right away (lines left over
/// on each side; it matches the diff unless lines moved), the exact diff
/// runs in a background isolate, and listeners hear about it only when the
/// exact number differs from the estimate.
///
/// Shared, not per reader: the session thread, its plan, its closing card
/// and the 1:1 chat each had their own cache, so the same file was diffed
/// up to four times.
final class LineCountCache {
  LineCountCache._();

  static const _maxCached = 400;

  static final Map<(String?, String), LineCounts> _counts = {};
  static final List<(String?, String)> _queued = [];
  static final Set<(String?, String)> _inFlight = {};
  static final Set<void Function()> _listeners = {};
  static bool _flushScheduled = false;

  /// The counts for [before] → [after]: exact when already measured, the
  /// estimate otherwise (and the exact diff is then queued).
  static LineCounts of(String? before, String after) {
    final key = (before, after);
    if (_counts[key] case final cached?) return cached;
    final estimate = _estimate(before ?? '', after);
    _store(key, estimate);
    if (_fitsExactDiff(before ?? '', after)) _queue(key);
    return estimate;
  }

  /// [listener] runs when an exact count replaced a different estimate.
  static void addListener(void Function() listener) => _listeners.add(listener);

  static void removeListener(void Function() listener) =>
      _listeners.remove(listener);

  static void _store((String?, String) key, LineCounts counts) {
    if (_counts.length >= _maxCached) _counts.clear();
    _counts[key] = counts;
  }

  static void _queue((String?, String) key) {
    if (!_inFlight.add(key)) return;
    _queued.add(key);
    if (_flushScheduled) return;
    _flushScheduled = true;
    // One isolate per batch: a thread opening asks for every file in the
    // same frame, so they all travel together.
    scheduleMicrotask(() => unawaited(_flush()));
  }

  static Future<void> _flush() async {
    _flushScheduled = false;
    final batch = [..._queued];
    _queued.clear();
    final List<LineCounts> exact;
    try {
      exact = await runOffThread(_exactBatch, [
        for (final (before, after) in batch) (before ?? '', after),
      ]);
    } on Object {
      // The estimate stays: it is what the thread already shows.
      _inFlight.removeAll(batch);
      return;
    }
    var changed = false;
    for (final (index, key) in batch.indexed) {
      _inFlight.remove(key);
      if (_counts[key] != exact[index]) {
        _store(key, exact[index]);
        changed = true;
      }
    }
    if (!changed) return;
    for (final listener in [..._listeners]) {
      listener();
    }
  }

  /// Bigger files never get the exact diff ([computeLineDiff] refuses
  /// them), so their estimate is already the final number.
  static bool _fitsExactDiff(String before, String after) =>
      _lineCount(before) <= kMaxDiffLines && _lineCount(after) <= kMaxDiffLines;

  static int _lineCount(String text) {
    if (text.isEmpty) return 0;
    var lines = 1;
    for (final unit in text.codeUnits) {
      if (unit == 0x0A) lines++;
    }
    return lines;
  }

  /// Runs in the background isolate.
  static List<LineCounts> _exactBatch(List<(String, String)> pairs) => [
    for (final (before, after) in pairs) _exact(before, after),
  ];

  static LineCounts _exact(String before, String after) {
    final diff = computeLineDiff(before, after);
    if (diff == null) return _estimate(before, after);
    return (
      added: diff.where((line) => line.type == LineDiffType.added).length,
      removed: diff.where((line) => line.type == LineDiffType.removed).length,
    );
  }

  /// Lines left over on each side. O(n); blind to lines that only moved.
  static LineCounts _estimate(String before, String after) {
    final remaining = <String, int>{};
    // Same reading as [computeLineDiff]: an empty file has no lines.
    for (final line in before.isEmpty ? const <String>[] : before.split('\n')) {
      remaining[line] = (remaining[line] ?? 0) + 1;
    }
    var added = 0;
    for (final line in after.isEmpty ? const <String>[] : after.split('\n')) {
      final left = remaining[line] ?? 0;
      if (left > 0) {
        remaining[line] = left - 1;
      } else {
        added++;
      }
    }
    final removed = remaining.values.fold(0, (sum, left) => sum + left);
    return (added: added, removed: removed);
  }
}
