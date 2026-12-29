import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'graph.dart';
import 'simulation.dart';

const visitedColor = Color(0xff64dba1);
const activeColor = Color(0xff67baff);
const proposalColor = Color(0xffc29cff);

IconData kindIcon(LogicKind kind) => switch (kind) {
  LogicKind.view => Icons.web,
  LogicKind.component => Icons.widgets_outlined,
  LogicKind.event => Icons.touch_app_outlined,
  LogicKind.condition ||
  LogicKind.rule ||
  LogicKind.validation => Icons.alt_route,
  LogicKind.api => Icons.cloud_outlined,
  LogicKind.persistence => Icons.storage,
  LogicKind.parallel => Icons.call_split,
  LogicKind.notification => Icons.notifications_none,
  LogicKind.error => Icons.error_outline,
  LogicKind.result => Icons.check_circle_outline,
  LogicKind.subflow => Icons.account_tree_outlined,
  LogicKind.state => Icons.memory,
  LogicKind.navigation => Icons.navigation_outlined,
  LogicKind.asyncEvent => Icons.schedule,
  LogicKind.action => Icons.bolt,
};

class GraphLayout {
  final nodes = <String, Rect>{};
  late final Size size;
  GraphLayout(List<LogicNode> items, List<LogicEdge> edges) {
    final layers = <List<String>>[];
    final counts = {for (final n in items) n.id: 0};
    final targets = <String, List<String>>{};
    for (final e in edges) {
      if (!counts.containsKey(e.from) || !counts.containsKey(e.to)) continue;
      counts[e.to] = counts[e.to]! + 1;
      (targets[e.from] ??= []).add(e.to);
    }
    // Break cycles deterministically without removing the back edge.
    while (counts.isNotEmpty) {
      final row = counts.keys.where((k) => counts[k] == 0).take(5).toList();
      if (row.isEmpty) row.add(counts.keys.first);
      layers.add(row);
      for (final k in row) {
        counts.remove(k);
        for (final v in targets[k] ?? const <String>[]) {
          if (counts.containsKey(v)) counts[v] = counts[v]! - 1;
        }
      }
    }
    final width = layers.fold(1, (v, r) => math.max(v, r.length)) * 238.0 + 24;
    size = Size(width, math.max(150, layers.length * 133.0 + 15));
    for (final (i, row) in layers.indexed) {
      for (final (j, k) in row.indexed) {
        nodes[k] = Rect.fromLTWH(
          (width - row.length * 238) / 2 + 16 + j * 238,
          i * 133 + 22,
          206,
          78,
        );
      }
    }
  }
}

class LinkPainter extends CustomPainter {
  final GraphLayout layout;
  final List<LogicEdge> edges;
  final LogicRun run;
  final int step;
  final Animation<double> pulse;
  final bool motion;
  final Set<(String, String, String)> added, removed;
  final Set<String> changed;
  LinkPainter(
    this.layout,
    this.edges,
    this.run,
    this.step,
    this.pulse,
    this.motion,
    this.added,
    this.removed,
    this.changed,
  ) : super(repaint: motion ? pulse : null);

  @override
  void paint(Canvas canvas, Size size) {
    final visited = run.through(step);
    final current = run.frames.elementAtOrNull(step + 1) ?? const <String>[];
    for (final e in edges) {
      final origin = layout.nodes[e.from], dest = layout.nodes[e.to];
      if (origin == null || dest == null) continue;
      final a = origin.bottomCenter, b = dest.topCenter;
      final bend = (a.dy + b.dy) / 2;
      final path = Path()..moveTo(a.dx, a.dy);
      if (b.dy - a.dy > 100 || b.dy <= a.dy) {
        final side = math.max(origin.right, dest.right) + 9;
        path
          ..lineTo(a.dx, a.dy + 13)
          ..lineTo(side, a.dy + 13)
          ..lineTo(side, b.dy - 13)
          ..lineTo(b.dx, b.dy - 13)
          ..lineTo(b.dx, b.dy);
      } else if (a.dx == b.dx) {
        path.lineTo(b.dx, b.dy);
      } else {
        final r = (b.dx - a.dx).sign * 9;
        path
          ..lineTo(a.dx, bend - 9)
          ..quadraticBezierTo(a.dx, bend, a.dx + r, bend)
          ..lineTo(b.dx - r, bend)
          ..quadraticBezierTo(b.dx, bend, b.dx, bend + 9)
          ..lineTo(b.dx, b.dy);
      }
      final hit =
          visited.contains(e.to) &&
          visited.contains(e.from) &&
          run.taken.contains(e.key);
      final skip =
          run.decisions.containsKey(e.from) &&
          visited.contains(e.from) &&
          !run.taken.contains(e.key);
      final uncertain = [
        LogicEvidence.inferred,
        LogicEvidence.pending,
      ].contains(e.evidence);
      final plus = added.contains(e.key), minus = removed.contains(e.key);
      final color = minus
          ? AppColors.errInk
          : hit || plus
          ? visitedColor
          : skip
          ? AppColors.inkFaint
          : changed.contains(e.from)
          ? AppColors.brass
          : AppColors.inkSoft;
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = hit ? 2.6 : 1.5
        ..color = color;
      final metric = path.computeMetrics().first;
      if (skip || uncertain || minus) {
        for (double d = 0; d < metric.length; d += 9) {
          canvas.drawPath(metric.extractPath(d, d + (uncertain ? 2 : 5)), line);
        }
      } else {
        canvas.drawPath(path, line);
      }
      canvas.drawPath(
        Path()
          ..moveTo(b.dx - 5, b.dy - 7)
          ..lineTo(b.dx, b.dy)
          ..lineTo(b.dx + 5, b.dy - 7),
        line,
      );
      final label = [
        if (plus) '+',
        if (minus) '−',
        if (uncertain) '?',
        if (e.label.isNotEmpty) e.label,
      ].join(' ');
      if (label.isNotEmpty) {
        final t = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontFamily: AppFonts.mono,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 91);
        final center = metric
            .getTangentForOffset(metric.length * .55)!
            .position;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: t.width + 10, height: 20),
            const Radius.circular(5),
          ),
          Paint()..color = AppColors.panel,
        );
        t.paint(canvas, center - Offset(t.width / 2, t.height / 2));
        t.dispose();
      }
      if (visited.contains(e.from) &&
          run.taken.contains(e.key) &&
          current.contains(e.to) &&
          motion &&
          pulse.isAnimating) {
        final p = metric
            .getTangentForOffset(metric.length * pulse.value)!
            .position;
        canvas.drawCircle(
          p,
          8,
          Paint()
            ..color = visitedColor
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        canvas.drawCircle(p, 4, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(LinkPainter oldDelegate) => true;
}

class DotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.rule;
    for (double x = 12; x < size.width; x += 20) {
      for (double y = 12; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), .9, paint);
      }
    }
  }

  @override
  bool shouldRepaint(DotPainter oldDelegate) => false;
}

class MiniPainter extends CustomPainter {
  final GraphLayout layout;
  final TransformationController camera;
  final Size viewport;
  final String selected;
  MiniPainter(this.layout, this.camera, this.viewport, this.selected)
    : super(repaint: camera);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.scale(
      size.width / layout.size.width,
      size.height / layout.size.height,
    );
    for (final entry in layout.nodes.entries) {
      canvas.drawRect(
        entry.value,
        Paint()
          ..color = entry.key == selected
              ? AppColors.brass
              : AppColors.inkFaint,
      );
    }
    canvas.drawRect(
      Rect.fromPoints(
        camera.toScene(Offset.zero),
        camera.toScene(viewport.bottomRight(Offset.zero)),
      ),
      Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * layout.size.width / size.width,
    );
  }

  @override
  bool shouldRepaint(MiniPainter oldDelegate) => true;
}
