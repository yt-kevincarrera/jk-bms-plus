import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../bms_service.dart';
import '../../metrics/advice_engine.dart';
import '../../metrics/weak_cell_ranking.dart';
import '../../model/bms_snapshot.dart';
import '../../protocol/ant_constants.dart';
import '../../protocol/bms_brand.dart';
import '../cell_history_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/cockpit.dart';
import '../widgets/cell_deviation.dart';

/// Every cell at once, coloured by how far it sits from the pack average.
///
/// A grid rather than a twenty-row list: twenty cells fit on one screen, and a
/// cell out of line should be findable without scrolling or reading a number.
class CellsTab extends StatelessWidget {
  const CellsTab({required this.service, required this.snapshot, super.key});

  final BmsService service;
  final BmsSnapshot? snapshot;

  static const double _watchDeviation = cellWatchDeviation;
  static const double _badDeviation = cellBadDeviation;

  @override
  Widget build(BuildContext context) {
    final t = AppL10n.of(context);
    final s = snapshot;
    if (s == null) {
      return WaitingForData(message: t.waitingFor(t.waitingCellVoltages));
    }

    final avg = s.averageCellVoltage;
    final hasResistances = s.cellResistances?.isNotEmpty ?? false;
    // The BMS's own list where it gives one (an ANT does), the inference
    // from the cell voltages where it does not (a JK).
    final balancing = s.balancingCells;
    final reported = s.reportedBalancingCells;
    final ant = s.brand == BmsBrand.ant ? service.lastAntStatus : null;
    // An ANT balancer stopped by heat is not "idle" and is not "working".
    final stoppedByHeat =
        ant != null && antBalancerFaultCodes.contains(ant.balancerCode);

    // The cell furthest from the average, named only once it is worth a look.
    var worst = 0;
    for (var i = 1; i < s.cellVoltages.length; i++) {
      if ((s.cellVoltages[i] - avg).abs() >
          (s.cellVoltages[worst] - avg).abs()) {
        worst = i;
      }
    }
    final worstDeviation = s.cellVoltages.isEmpty
        ? 0.0
        : (s.cellVoltages[worst] - avg).abs();
    final flagged = worstDeviation > _watchDeviation;

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        TelemetryStrip(
          size: 38,
          items: [
            TelemetryDatum(
              t.cellDelta,
              (s.deltaCellVoltage * 1000).round().toString(),
              unit: 'mV',
              color: _colourFor(context, s.deltaCellVoltage / 2),
              note: flagged ? t.cellsWatchOne(worst + 1) : null,
              noteColor: flagged
                  ? (worstDeviation > _badDeviation
                        ? context.colors.bad
                        : context.colors.watch)
                  : null,
            ),
            TelemetryDatum(t.average, avg.toStringAsFixed(3), unit: 'V'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              _extremeLine(
                context,
                Icons.arrow_downward,
                context.colors.textSecondary,
                t.cellsLowest(
                  s.minCellIndex,
                  s.minCellVoltage.toStringAsFixed(3),
                ),
              ),
              _extremeLine(
                context,
                Icons.arrow_upward,
                context.colors.textSecondary,
                t.cellsHighest(
                  s.maxCellIndex,
                  s.maxCellVoltage.toStringAsFixed(3),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: CellDeviationChart(
            volts: s.cellVoltages,
            average: avg,
            watchVolts: _watchDeviation,
            badVolts: _badDeviation,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
          child: CellTable(
            volts: s.cellVoltages,
            colours: [
              for (final v in s.cellVoltages) _cellColour(context, v - avg),
            ],
            balancing: balancing,
            resistances: hasResistances ? s.cellResistances : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          // The figure under each tile is what JK reports per cell, which is
          // the balance lead and its connection. Unlabelled it read as the
          // cell's own resistance.
          child: Text(
            hasResistances
                ? '${t.cellsDeviationHint} ${t.cellsResistanceNote}'
                : t.cellsDeviationHint,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: context.colors.textFaint,
            ),
          ),
        ),
        // The grid is this instant. How the cells moved against each other
        // through the last ride or charge is on disk, and this is the way in.
        if (service.repository case final repo?)
          if (service.activeDeviceId case final id?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CellHistoryScreen(
                        repository: repo,
                        deviceId: id,
                        packName: service.activeDevice?.name.isNotEmpty == true
                            ? service.activeDevice!.name
                            : id,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.stacked_line_chart, size: 18),
                  label: Text(t.cellHistoryOpen),
                ),
              ),
            ),
        Section(
          title: t.balancingTitle,
          trailing: Pill(
            s.balancerActive
                ? t.balancerWorking
                : stoppedByHeat
                ? t.balancerStoppedByHeat
                : t.balancerIdle,
            color: s.balancerActive
                ? context.colors.cool
                : stoppedByHeat
                ? context.colors.bad
                : context.colors.textFaint,
            icon: s.balancerActive ? Icons.bolt : null,
          ),
          // Said of a JK, which is an active balancer. An ANT's balancer can
          // be either kind and the frame does not say, so nothing is claimed.
          intro: s.brand == BmsBrand.jk ? t.balanceActiveNote : null,
          children: [
            if (ant != null)
              InfoRow(
                t.antBalancer,
                ant.balancerCode < antBalancerText.length
                    ? t.antBalancerCode('${ant.balancerCode}')
                    : t.antUnknownCode(
                        ant.balancerCode.toRadixString(16).padLeft(2, '0'),
                      ),
                valueColor: stoppedByHeat ? context.colors.bad : null,
              ),
            if (s.balanceCurrent != null)
              InfoRow(
                t.balanceCurrent,
                '${s.balanceCurrent!.toStringAsFixed(3)} A',
                valueColor: s.balancerActive ? context.colors.cool : null,
              ),
            if (s.balancingAction != null)
              InfoRow(t.balanceDirection, switch (s.balancingAction!) {
                0x01 => t.balanceDirectionCharge,
                0x02 => t.balanceDirectionDischarge,
                _ => t.balanceDirectionOff,
              }, dim: s.balancingAction == 0),
            InfoRow(
              t.balanceWhichCells,
              reported == null
                  ? t.balanceWhichCellsValue
                  : reported.contains(true)
                  ? t.balanceWhichCellsReported(
                      [
                        for (var i = 0; i < reported.length; i++)
                          if (reported[i]) '${i + 1}',
                      ].join(', '),
                    )
                  : t.balanceWhichCellsNoneReported,
              dim: reported == null || !reported.contains(true),
            ),
            // Which cells were clearly the lowest at rest over the last
            // month, from the stored readings. It used to count only the
            // current connection, loaded readings included, so it started
            // from nothing every time and ranked lead resistance alongside
            // charge.
            WeakCellRankingRow(service: service),
          ],
        ),
        // An "estimated internal resistance" row used to sit here reading
        // "needs current steps" for ever: nothing computes it. An ANT reports
        // neither lead resistances nor their warnings, so it gets no section.
        if (hasResistances || s.wireResistanceWarningMask != null)
          Section(
            title: t.resistanceTitle,
            children: [
              InfoRow(
                t.resistanceSource,
                t.resistanceSourceValue,
                dim: true,
                last: s.wireResistanceWarningMask == null,
              ),
              if (s.wireResistanceWarningMask != null)
                InfoRow(
                  t.resistanceWireWarnings,
                  s.wireResistanceWarningMask == 0
                      ? t.none
                      : '0x${s.wireResistanceWarningMask!.toRadixString(16)}',
                  valueColor: s.wireResistanceWarningMask == 0
                      ? null
                      : context.colors.watch,
                  last: true,
                ),
            ],
          ),
      ],
    );
  }

  Widget _extremeLine(
    BuildContext context,
    IconData icon,
    Color colour,
    String text,
  ) => Row(
    children: [
      Icon(icon, size: 13, color: colour),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            color: context.colors.textSecondary,
            fontFeatures: AppTheme.tabular,
          ),
        ),
      ),
    ],
  );

  /// Colour for the delta readout, where any value is a magnitude rather than a
  /// direction.
  Color _colourFor(BuildContext context, double deviation) {
    final d = deviation.abs();
    if (d > _badDeviation) return context.colors.bad;
    if (d > _watchDeviation) return context.colors.watch;
    return context.colors.good;
  }

  /// Colour for one cell: ink unless it is out of line. Being the highest or
  /// the lowest of twenty cells within a few millivolts is not news.
  Color _cellColour(BuildContext context, double deviation) {
    if (deviation.abs() > _badDeviation) return context.colors.bad;
    if (deviation.abs() > _watchDeviation) return context.colors.watch;
    return context.colors.textPrimary;
  }
}

/// The weak-cell ranking row, read from the stored month rather than the
/// connection. Loads once per pack: a ranking over thirty days does not move
/// in the minutes a tab stays open.
class WeakCellRankingRow extends StatefulWidget {
  const WeakCellRankingRow({required this.service, super.key});

  final BmsService service;

  @override
  State<WeakCellRankingRow> createState() => _WeakCellRankingRowState();
}

class _WeakCellRankingRowState extends State<WeakCellRankingRow> {
  String? _device;
  Future<WeakCellRanking>? _ranking;

  @override
  Widget build(BuildContext context) {
    final t = AppL10n.of(context);
    final repo = widget.service.repository;
    final device = widget.service.activeDeviceId;
    if (device != _device) {
      _device = device;
      _ranking = repo == null || device == null
          ? null
          : repo.weakCellRanking(device);
    }
    final needed = VerdictThresholds.defaults.weakCellMinReadings;
    return FutureBuilder<WeakCellRanking>(
      future: _ranking,
      builder: (context, snap) {
        final r = snap.data;
        if (r == null) {
          return InfoRow(
            t.balanceRanking,
            _ranking == null ? t.balanceRankingNeedsHistory : '...',
            dim: true,
            last: true,
          );
        }
        if (!r.isEnough(needed)) {
          return InfoRow(
            t.balanceRanking,
            t.balanceRankingNeedsHistory,
            dim: true,
            hint: t.balanceRankingProgress('${r.readings}', '$needed'),
            last: true,
          );
        }
        return InfoRow(
          t.balanceRanking,
          [
            for (final e in r.top)
              t.balanceRankingEntry(
                '${e.cell}',
                (e.share * 100).toStringAsFixed(0),
              ),
          ].join(',  '),
          hint: t.balanceRankingBasis('${r.readings}'),
          last: true,
        );
      },
    );
  }
}
