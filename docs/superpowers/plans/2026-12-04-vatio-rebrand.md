# Vatio Rebrand Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename JK BMS + to Vatio, give it the "La V que carga" icon, and replace Horizonte R with the neutral graphite system where colour is earned.

**Architecture:** The palette keeps its `AppPalette` API so the ~600 call sites keep compiling, but `good` and `cool` now resolve to ink and a new `volt` carries the three brand jobs. A per-site audit then moves the energy, primary-action and selection uses to `volt`. Three screens (Ahora, Celdas, Viaje) get the mockup composition; everything else inherits the theme.

**Tech Stack:** Flutter 3.41, Material 3, `flutter_launcher_icons`, `image` (icon generator), Barlow/Barlow Condensed (OFL).

**Spec:** `docs/superpowers/specs/2026-12-04-vatio-rebrand-design.md`. Mockup: `docs/design/celda-proposal.html`. Mark: `docs/design/vatio-mark.svg`.

## Global Constraints

- `applicationId`/`namespace` stay `dev.selector.jk_bms`. Dart package `jk_bms`, SQLite file, notification channel IDs, method channel and `jk-bms-backup-*` names stay.
- Nothing about what is read from the BMS or how changes. Read-only stays read-only.
- Token values exactly as spec §4.1. `ColorScheme.primary` = volt.
- Small text ≥ 4.5:1 against its background in both modes.
- No em dash in any copy. `.arb` edits are surgical (`replaceFirst`), then `flutter gen-l10n`; `git diff --stat` under 20 lines per `.arb`.
- Stage explicit paths only; never `git add -A`. No AI attribution in commits.
- Persisted System/Light/Dark appearance and 200 % text single-line readouts keep working.

## Review Focus

1. **Low charge on the energy bar** — at SOC ≤ 15 the filled segments are amber, at ≤ 7 red, never volt. Test in Task 3.
2. **Light mode** — volt is ink there; the primary button must still be readable (`onVolt` on `volt` ≥ 4.5:1). Test in Task 1.
3. **Alert active** — when a ride/charge alert or warning is up, the status line is amber/red and the "Todo en orden" line is gone. Existing alert tests cover the banner; Task 3 adds the status-line colour test.
4. **200 % text** — the two side-by-side trip readings must stack instead of clipping. Test in Task 6.
5. **No learned range** — "Te quedan" on the trip screen shows `--` and the not-learned text, not 0 km. Test in Task 6.

---

### Task 1: Tokens, fonts and theme

**Files:**
- Modify: `lib/src/ui/theme.dart`, `pubspec.yaml` (fonts block)
- Create: `assets/fonts/Barlow-Regular.ttf`, `Barlow-Medium.ttf`, `Barlow-SemiBold.ttf`, `BarlowCondensed-SemiBold.ttf`, `assets/fonts/OFL-Barlow.txt` (from github.com/google/fonts `ofl/barlow` and `ofl/barlowcondensed`)
- Delete: `assets/fonts/BarlowCondensed-SemiBoldItalic.ttf` once nothing references it
- Test: `test/theme_tokens_test.dart`

**Interfaces:**
- Produces: `AppPalette` gains `Color volt`, `Color onVolt`, `Color empty`; `good` and `cool` return ink (`scheme.onSurface`); `goodDim` returns `scheme.surfaceContainerHigh`. Static `AppTheme.volt = Color(0xFFD4F53C)`. `AppTheme.readout(...)` is upright `BarlowCondensed` w600. `ThemeData.fontFamily = 'Barlow'`.

- [ ] Write `theme_tokens_test.dart`: for both brightnesses, `primary == volt`; dark `volt == 0xFFD4F53C`, light `volt == 0xFF141414`; `good == textPrimary`; contrast(textFaint, surface) ≥ 4.5, contrast(textSecondary, surface) ≥ 4.5, contrast(onVolt, volt) ≥ 4.5, contrast(watch, surface) ≥ 3 and contrast(bad, surface) ≥ 3; light `cold` ≥ 4.5 on surface; `readout(20).fontStyle != FontStyle.italic`. Contrast via WCAG relative luminance helper in the test.
- [ ] Run it; expect failures on volt/good.
- [ ] Rewrite `palette()` with spec §4.1 values (surface = bg, surfaceContainer = raised, surfaceContainerHigh = high, outlineVariant = line, onSurfaceVariant = ink-2, textFaint = ink-3). Pick light `cold` (a blue ≥ 4.5:1, e.g. `0xFF2F64B0`). Keep `AppTheme.resolve` mapping the static constants. Card theme: no border side. FilledButton: volt/onVolt, radius 10, 52 dp. Navigation bar: label/icon ink-3 unselected, ink selected, transparent indicator (the volt bar is drawn in Task 3). Add `fontFamily: 'Barlow'`.
- [ ] Add fonts to pubspec; remove the italic face and its style key.
- [ ] `flutter test test/theme_tokens_test.dart` passes; `flutter analyze` clean.
- [ ] Commit `Neutral graphite tokens, volt accent and Barlow type`.

### Task 2: Colour audit (good, goodDim, cool)

**Files:** every `lib/` file referencing `.good`, `.goodDim`, `.cool`, `AppTheme.good`, `AppTheme.cool`, `colorScheme.primary`/`primaryContainer`.

**Interfaces:** Consumes Task 1's `volt`.

Rule per call site (spec §1, §4.1):
- Energy available (charge fill, charging bolt while current flows in), the one primary action, the selected tab/segment indicator, the recording dot → `volt`.
- A normal status or a plain datum → leave as `good`/`cool` (now ink) or drop the colour argument.
- Charts that need a series colour (sparklines, trend charts) → `textSecondary` for the line; keep watch/bad thresholds as they are.
- `Pill` badges like "Balanceando" → ink-2 (`textSecondary`).

- [ ] List the sites (`grep -rnE "\.(good|goodDim|cool)\b|colorScheme\.primary" lib`), classify each, edit.
- [ ] Full suite green (`flutter test`), `flutter analyze` clean. Any test that asserted the old cyan colour is updated to the new rule, not deleted.
- [ ] Commit `Keep volt for energy, action and place; normal is ink`.

### Task 3: Shared components

**Files:** `lib/src/ui/widgets/instruments.dart` (`ChargeSegments`), `lib/src/ui/widgets/common.dart` (`StatusBand`, `Section`, `StatCard`), `lib/src/ui/widgets/cockpit.dart` (`CockpitPanel`, `SportSignature`, `TelemetryStrip`), `lib/src/ui/home_shell.dart` (navigation bar), `lib/src/ui/tabs/battery_tab.dart` (segmented control).
- Test: `test/vatio_components_test.dart`

**Interfaces:**
- Produces: `ChargeSegments({required double soc, required String label, double low = 15, double critical = 7})`; fill colour is `volt` above `low`, `watch` at ≤ `low`, `bad` at ≤ `critical`; straight rectangular segments (no slant), 20 of them, 10 dp tall, 3 dp gaps, empty = `palette.empty`.
- `StatusBand` with `PackHealth.good` renders icon and text in `textSecondary` and no background; watch/bad keep their colours.
- `CockpitPanel` renders its child with no border and no fill.
- `SportSignature` is removed (and every use).
- Navigation: selected destination shows a 22 × 3 dp `volt` bar above its icon.

- [ ] Tests: pump `ChargeSegments(soc: 48)`, `(soc: 12)`, `(soc: 5)` and read the painter's `fill` (expose `@visibleForTesting Color fillFor(AppPalette, double soc)` as a static) → volt, watch, bad. `StatusBand(health: good)` text style colour == `textSecondary`. Pump the shell nav (or the extracted nav widget) and find a `Container`/`DecoratedBox` with colour volt above the selected item.
- [ ] Implement; pass the thresholds from `settings.rideAlerts` (`lowChargeWarn`, `criticalChargeWarn`) where callers have settings.
- [ ] Suite + analyze green. Commit `Straight energy bar, quiet status line, volt tab marker`.

### Task 4: Ahora

**Files:** `lib/src/ui/tabs/now_tab.dart`, `lib/src/ui/widgets/instruments.dart` (`RangeInstrument`).

Layout (spec §4.4, mockup "Ahora"): status line → "Autonomía actual estimada" caption → big range reading (112 dp, stacked rules for 200 % unchanged) → band text with `· N Wh/km` appended when learned → `ChargeSegments` → row: SOC `%` reading (30 dp) left, `remaining Ah` right → SOC drift note (watch) → charge ETA row with volt bolt only while charging → telemetry trio → full-pack range row with its provenance note → trip strip → everything else as today (current/delta strip, sparkline, Sesión, Pack) as open sections with hairlines. The standalone `Wh/km` line is removed (it moved into the band).

- [ ] Update any `now_tab` test expectations that depended on the old order or on the separate Wh/km line; keep `t.rangeCurrent`, `socNoteAhead/Behind` and the full-pack provenance strings asserted present.
- [ ] Implement. Suite + analyze green. Commit `Ahora in the Vatio layout`.

### Task 5: Celdas

**Files:** `lib/src/ui/tabs/cells_tab.dart`, `lib/src/ui/widgets/gauges.dart` (`CellTile`) or a new `lib/src/ui/widgets/cell_deviation.dart`.
- Test: `test/cells_layout_test.dart`

**Interfaces:**
- Produces: `CellDeviationChart({required List<double> volts, required double average, required double watchVolts})` (thin bars around a midline, amber when `|v - avg| > watchVolts`, otherwise `textFaint`), and `CellTable({required List<double> volts, required Set<int> flagged})` (4 columns, no boxes, index caption + value, flagged values in watch).

Delta reads in mV (`(delta * 1000).round()`), average in V with 3 decimals. When any cell exceeds `_watchDeviation`, show "Vigilar celda N" (new string `cellsWatchOne`, es "Vigilar celda {n}", en "Watch cell {n}") under the delta. Keep lowest/highest lines (neutral icons), balancing info, resistances, weak-cell ranking and "Ver historial".

- [ ] Test: 20 cells with one at −19 mV → one amber bar, one flagged table value, text "Vigilar celda 14"; all within 2 mV → no amber anywhere and no "Vigilar".
- [ ] Implement, add the string to both `.arb` surgically, `flutter gen-l10n`. Suite + analyze green. Commit `Cells as a deviation chart and a plain table`.

### Task 6: Viaje

**Files:** `lib/src/ui/trip_screen.dart`, `lib/src/ui/widgets/cockpit.dart` (`RidingSpeedometer`).
- Test: `test/trip_screen_layout_test.dart`

Layout: header "Viaje" + recording dot in volt → two equal hero readings: speed (`km/h · GPS` under) and "Te quedan" (new string `tripRangeLeft`, es "Te quedan", en "Range left") with range km and its band under → `ChargeSegments` + SOC/Ah row → distance and moving time (total under) → max · average and consumption rows → everything else as today (energy out, SOC used, pack, stretch, no-fix notice) → Pausar (outlined) / Terminar (filled volt). Wings painter is removed.

- [ ] Tests: at normal text the two hero readings share a `Row`; at `textScaler 2.0` they are in a `Column` and both texts are found unclipped (`tester.takeException()` null, no overflow). With an unlearned range, "Te quedan" shows `--`.
- [ ] Implement, strings surgically, gen-l10n. Suite + analyze green. Commit `Ride screen with speed and range side by side`.

### Task 7: Name

**Files:** `lib/l10n/app_es.arb`, `app_en.arb` (`appTitle`, `licenseRequestMessage`, `reportShareText`, `stuckStepForceStop`, any other "JK BMS +" mention), `lib/src/app.dart:238`, `lib/src/gps/location_source.dart:181`, `lib/src/data/exporter.dart:181`, `android/app/src/main/AndroidManifest.xml:58`, `android/.../HandsFreeRuntime.kt:52,125`, `android/.../HandsFreeHostService.kt:31` ("Vatio · Conexión automática"), `ios/Runner/Info.plist` (`CFBundleName`, `CFBundleDisplayName`, Bluetooth usage "…from your JK or ANT BMS…"), `tool/license_keygen.dart`, `README.md` (title and intro: Vatio, reads JK and ANT).

- [ ] `grep -rn "JK BMS +" lib android ios tool README.md` returns nothing except generated history; `report_test` still passes (it asserts `t.appTitle`).
- [ ] Commit `Rename the app to Vatio`.

### Task 8: Icon

**Files:** `tool/generate_icon.dart` (rewrite), `assets/icon/icon.png`, `icon_foreground.png`, new `assets/icon/icon_monochrome.png`, `pubspec.yaml` (`adaptive_icon_background: "#141516"`, `adaptive_icon_monochrome: assets/icon/icon_monochrome.png`), generated `android/app/src/main/res/**` and `ios/Runner/Assets.xcassets/AppIcon.appiconset/**`, new `android/app/src/main/res/drawable/ic_stat_vatio.xml` (white vector V, 24 dp), `lib/src/platform/alert_notifications.dart:93` and the foreground task / live notification icon to `ic_stat_vatio`, `android/app/src/main/res/drawable/widget_background.xml` + `layout/pack_widget.xml` colours (bg `#111112`, stroke `#2C2C2F`, text `#F2F2EF`/`#A3A39E`), `launch_background.xml` colour `#111112`.

Geometry from `docs/design/vatio-mark.svg` (1024 grid): path `M290,330 L512,744 L734,330`, stroke 112, round outer caps and round join; cuts 30 wide along `M502,550 L682,640` and `M573,418 L753,508`; segment beyond the second cut at 32 % alpha. Generator draws it with thick-line rasterising (capsules for round caps, a disc at the vertex), full-bleed on `#141516` for `icon.png`, scaled into the centre 52 % on transparent for the foreground, and the monochrome layer in white with the dim segment at 32 % alpha.

- [ ] Run `dart run tool/generate_icon.dart && dart run flutter_launcher_icons`; open `assets/icon/icon.png` and compare with the SVG.
- [ ] Commit `Vatio icon, monochrome layer and notification glyph`.

### Task 9: Evidence, docs, release

**Files:** `test/visual/capture_screens_test.dart` (skipped unless `--dart-define=CAPTURE=true`), `docs/design/vatio-evidence/*.png`, `docs/design/vatio.md`, rename `docs/design/celda-proposal.html` mark section note (it predates the name), `pubspec.yaml` version `2.33.0+2081`.

- [ ] Capture harness: `FakeLink` + `JkFrameBuilder.cellInfo` (20 cells around 3.689 V, SOC 48, 21.6 Ah, 45 Ah) delivered to a `BmsService`, then pump `NowTab`, `CellsTab`, `TripScreen` inside `MaterialApp(theme: AppTheme.build(...))` at 390 × 844, fonts loaded, `RepaintBoundary.toImage(pixelRatio: 2)` → PNG. Dark and light, plus Ahora at 200 %.
- [ ] Look at every PNG beside the mockup; fix differences that are not data.
- [ ] `docs/design/vatio.md`: what changed, links to evidence, "acceptance on a physical Android remains pending".
- [ ] Full `flutter test`, `flutter analyze`, em-dash grep over changed copy, `git log` messages free of AI attribution.
- [ ] Commit, push branch, PR, merge (merge commit), bump commit `Cut 2.33.0`, `tool/release.sh 2.33.0 "<notes>"` in the background, report the release link.
