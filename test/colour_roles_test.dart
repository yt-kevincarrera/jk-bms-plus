import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jk_bms/src/ui/theme.dart';
import 'package:jk_bms/src/ui/widgets/trip_map.dart';

void main() {
  test('the route ramp keeps four distinct colours, none of them ink', () {
    // The ramp used to borrow "good" and "cool". Both are ink now, and a
    // near-white line on map tiles cannot be seen.
    expect(tripMapPalette.toSet(), hasLength(tripMapPalette.length));
    for (final brightness in Brightness.values) {
      final ink = AppTheme.palette(brightness).textPrimary;
      expect(tripMapPalette, isNot(contains(ink)));
    }
  });
}
