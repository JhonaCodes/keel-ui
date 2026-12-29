import 'package:flutter/material.dart';
import 'supervisor_screen.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/integrations/keel_node/keel_node.dart';

DateTime nextSupervisorCutoff(DateTime now, TimeOfDay time) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
}

/// One entry point from Automode. Editing and cancellation live in the full panel.
class SupervisorPanel extends StatelessWidget {
  const SupervisorPanel({super.key, this.fleet});
  final SupervisorFleet? fleet;
  @override
  Widget build(BuildContext context) {
    final board = fleet ?? SupervisorFleet.instance;
    final t = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: board,
      builder: (context, _) {
        final active = board.active;
        final needs = active.where((r) => r.status == 'decision').length;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: Text(t.supervisorTitle),
            subtitle: Text(
              '${t.fleetActive} · ${active.length}   ${t.fleetCapacity} · ${board.used}/${board.capacity}'
              '${needs > 0 ? '  ·  ${t.fleetPending} $needs' : ''}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openSupervisor(context, fleet: board),
          ),
        );
      },
    );
  }
}

class SupervisorTime extends StatelessWidget {
  const SupervisorTime({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget field(int current, int count, ValueChanged<int> select) =>
        DropdownButton<int>(
          value: current,
          isDense: true,
          menuMaxHeight: 300,
          items: [
            for (var i = 0; i < count; i++)
              DropdownMenuItem(
                value: i,
                child: Text(i.toString().padLeft(2, '0')),
              ),
          ],
          onChanged: (v) {
            if (v != null) select(v);
          },
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        field(value.hour, 24, (h) => onChanged(value.replacing(hour: h))),
        const Text(' : '),
        field(value.minute, 60, (m) => onChanged(value.replacing(minute: m))),
      ],
    );
  }
}
