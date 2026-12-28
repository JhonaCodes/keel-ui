import 'package:flutter_test/flutter_test.dart';
import 'package:keel_ui/src/modules/dock/model/dock_state.dart';

void main() {
  test('Keel AI starts at 600 and expands independently up to 750', () {
    const dock = DockState();
    expect(dock.panelWidth(1440), 600);
    expect(dock.dragged(999, 1440).panelWidth(1440), 600);
    expect(dock.panelWidth(1100), 600);
    final wide = dock.dragged(-200, 1440);
    expect(wide.panelWidth(1440), 750);
    expect(wide.panelWidth(1200), 660);
    expect(wide.dragged(30, 1200).panelWidth(1200), 630);
    expect(wide.copyWith(panel: DockPanel.flow).panelWidth(1440), 400);
    expect(wide.copyWith(panel: DockPanel.automode).panelWidth(1440), 640);
  });
  test('AutoMode starts wider, with the former maximum as its minimum', () {
    const dock = DockState(panel: DockPanel.automode);
    expect(dock.panelWidth(1440), 640);
    expect(dock.dragged(500, 1440).panelWidth(1440), 560);
    final wide = dock.dragged(-500, 1440);
    expect(wide.panelWidth(1440), 800);
    expect(wide.panelWidth(1100), 560);
    expect(wide.dragged(30, 1200).panelWidth(1200), 630);
    expect(wide.copyWith(panel: DockPanel.keelAi).panelWidth(1440), 600);
    expect(
      wide.copyWith(panel: DockPanel.flow).dragged(-500, 1440).panelWidth(1440),
      560,
    );
  });
}
