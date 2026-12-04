import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/src/ui/theme.dart';

// Volt is the scheme's primary, and Material paints primary into every
// control it was not told otherwise about. These are the ones the app uses:
// left alone, settings became a column of lime toggles and every dialog had
// two lime "primary" actions.
void main() {
  final theme = AppTheme.build();
  final p = AppTheme.palette(Brightness.dark);
  const on = {WidgetState.selected};
  const off = <WidgetState>{};

  test('text buttons are ink, not a second primary action', () {
    expect(
      theme.textButtonTheme.style?.foregroundColor?.resolve(off),
      p.textPrimary,
    );
  });

  test('a switch that is on is ink, not volt', () {
    final s = theme.switchTheme;
    for (final states in [on, off]) {
      expect(s.thumbColor?.resolve(states), isNot(p.volt));
      expect(s.trackColor?.resolve(states), isNot(p.volt));
    }
    expect(s.trackColor?.resolve(on), p.textPrimary);
  });

  test('radios and checkboxes mark the choice in ink', () {
    expect(theme.radioTheme.fillColor?.resolve(on), p.textPrimary);
    expect(theme.checkboxTheme.fillColor?.resolve(on), p.textPrimary);
  });

  test('sliders, spinners, cursor and focus are not volt', () {
    expect(theme.sliderTheme.activeTrackColor, p.textPrimary);
    expect(theme.sliderTheme.thumbColor, p.textPrimary);
    expect(theme.progressIndicatorTheme.color, p.textSecondary);
    expect(theme.textSelectionTheme.cursorColor, p.textPrimary);
    final focused = theme.inputDecorationTheme.focusedBorder;
    expect(focused?.borderSide.color, p.textPrimary);
    expect(theme.listTileTheme.selectedColor, p.textPrimary);
  });

  test('the primary action keeps volt', () {
    // FilledButton reads primary straight from the scheme.
    expect(theme.colorScheme.primary, p.volt);
  });
}
