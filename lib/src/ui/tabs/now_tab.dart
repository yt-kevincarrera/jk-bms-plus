import 'dart:async';

import 'package:flutter/material.dart';
import '../../platform/screen_awake.dart';

import '../../../l10n/app_localizations.dart';
import '../../app_settings.dart';
import '../../ble/waiting_diagnosis.dart';
import '../../bms_service.dart';
import '../../protocol/bms_brand.dart';
import '../../metrics/charge_alerts.dart';
import '../../metrics/charge_eta.dart';
import '../../metrics/range_outlook.dart';
import '../../metrics/soc_trust.dart';
import '../../model/bms_snapshot.dart';
import '../bms_code_labels.dart';
import '../theme.dart';
import '../warning_labels.dart';
import '../widgets/common.dart';
import '../widgets/cockpit.dart';
import '../../metrics/ride_alerts.dart';
import '../../metrics/trip_recorder.dart';
import '../trip_screen.dart';
import '../widgets/gauges.dart';
import '../widgets/instruments.dart';

/// The riding screen. One glance should answer two questions: can I keep going,
/// and is anything wrong.
class NowTab extends StatefulWidget {
  const NowTab({
    required this.service,
    required this.snapshot,
    required this.settings,
    super.key,
  });

  final BmsService service;
  final BmsSnapshot? snapshot;
  final AppSettings settings;

  @override
  State<NowTab> createState() => _NowTabState();
}

class _NowTabState extends State<NowTab> {
  /// Redraws the waiting screen while there is nothing else to redraw it.
  /// Readings drive every rebuild once they arrive; until then the counters
  /// this screen explains itself with change without anything repainting.
  Timer? _waitingTick;

  @override
  void initState() {
    super.initState();
    _waitingTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.snapshot == null) setState(() {});
    });
  }

  @override
  void dispose() {
    _waitingTick?.cancel();
    ScreenAwakeKeeper.release();
    super.dispose();
  }

  /// The reason there is no reading yet, in the rider's words, with the
  /// evidence under it and the latest notices the service raised.
  List<Widget> _waitingExplanation(AppL10n t) {
    final service = widget.service;
    final stats = service.stats;
    final link = service.lastLinkState;
    final isAnt = service.brand == BmsBrand.ant;
    // ANT's own counters, not the JK ones: cellInfoFrames and
    // deviceInfoFrames never move for an ANT connection, and reusing them
    // here would describe a pack that is actually talking as silent, or as
    // "device info only" when its buffers are simply failing to frame.
    final reason = isAnt
        ? diagnoseWaiting(
            link: link,
            framesAccepted: stats.accepted,
            cellInfoFrames: service.antStatusFrames,
            heldBackFrames: 0,
            decodeFailures: service.decodeFailures,
            variantKnown: true,
            rejectedFrames: service.antRejectedFrames,
            // An ANT status held back is one that failed plausibility, which
            // is the pack's bytes not making sense, not a variant to pick.
            implausibleFrames: service.heldBackFrames,
          )
        : diagnoseWaiting(
            link: link,
            framesAccepted: stats.accepted,
            cellInfoFrames: service.cellInfoFrames,
            heldBackFrames: service.heldBackFrames,
            decodeFailures: service.decodeFailures,
            variantKnown: service.variant != null,
          );
    final why = switch (reason) {
      WaitingReason.linkDown => t.waitingWhyLinkDown,
      WaitingReason.noFrames => t.waitingWhyNoFrames,
      WaitingReason.onlyDeviceInfo => t.waitingWhyOnlyDeviceInfo,
      WaitingReason.variantUnknown => t.waitingWhyVariantUnknown,
      WaitingReason.decodeFailing => t.waitingWhyDecodeFailing,
      WaitingReason.unexplained => t.waitingWhyUnexplained,
    };
    // Terse and the same in every language, like the exception text it sits
    // beside: what the app saw, so a screenshot settles which stage stalled.
    final evidence = isAnt
        ? 'link ${link.name} · ${stats.bytesReceived} bytes · '
              '${t.antEvidence(service.antStatusFrames, service.antInfoFrames, service.antRejectedFrames)}'
              '${service.lastDecodeError == null ? '' : ' · ${service.lastDecodeError}'}'
        : 'link ${link.name} · ${stats.bytesReceived} bytes · '
              '${stats.accepted} frames ok · ${stats.badChecksum} bad checksum · '
              '${service.deviceInfoFrames} device info · '
              '${service.cellInfoFrames} cell info · '
              '${service.heldBackFrames} held back · '
              '${service.decodeFailures} undecodable · '
              '${service.snapshotsEmitted} emitted · '
              'variant ${service.variant?.name ?? '?'} · '
              'MTU ${service.negotiatedMtu ?? '?'}';
    final notices = service.recentProblems.take(3).toList();

    return [
      const SizedBox(height: 22),
      Text(
        why,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          height: 1.4,
          color: context.colors.textSecondary,
        ),
      ),
      const SizedBox(height: 12),
      SelectableText(
        evidence,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10.5,
          height: 1.35,
          fontFamily: 'monospace',
          color: context.colors.textFaint,
        ),
      ),
      if (notices.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text(
          t.systemNotices.toUpperCase(),
          style: TextStyle(
            fontSize: 10.5,
            letterSpacing: 0.8,
            color: context.colors.textFaint,
          ),
        ),
        const SizedBox(height: 6),
        for (final n in notices)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: SelectableText(
              n,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: context.colors.textFaint,
              ),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Applied from build rather than initState: it depends on whether a ride
    // is open, which changes while this screen is on show. The keeper only
    // touches the platform when the answer changes.
    ScreenAwakeKeeper.apply(
      widget.settings.screenAwake,
      riding: widget.service.trip.isActive,
    );
    final t = AppL10n.of(context);
    final s = widget.snapshot;
    if (s == null) {
      return WaitingForData(
        message: t.waitingFor(t.waitingFirstReading),
        children: _waitingExplanation(t),
      );
    }

    final service = widget.service;
    final history = service.history;
    final power = history.smoothedPower;
    final current = history.smoothedCurrent;
    final estimator = service.rangeEstimator;
    final outlook = service.rangeOutlook;

    final status = packStatusOf(s, chemistry: service.cutoffChemistry);

    // Whether the charge percentage can be taken at face value. The gauge and
    // the charge ETA ask the same question of the same reading, so they are
    // never allowed to answer it differently.
    final drift = SocTrust.defaults.check(
      soc: s.soc,
      current: s.current,
      capacityAh: s.nominalCapacityAh,
      highestCellVolts: s.cellVoltages.isEmpty ? null : s.maxCellVoltage,
      lowestCellVolts: s.cellVoltages.isEmpty ? null : s.minCellVoltage,
      full: SocTrust.fullAnchor(
        soc100Volts: service.lastSettings?.soc100Voltage,
        cellOvp: service.configuredCellOvp,
      ),
      empty: SocTrust.emptyAnchor(soc0Volts: service.lastSettings?.soc0Voltage),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        // An alert on screen speaks for the pack while it lasts; a quiet
        // "Todo en orden" above it would contradict it.
        _AlertBanner(
          service: service,
          settings: widget.settings,
          statusIsQuiet: status.health == PackHealth.good,
          statusLine: StatusBand(
            health: status.health,
            message: _statusMessage(t, status),
            // The band is tappable so "why does it say that" has an answer one
            // finger away, instead of being a colour you learn to ignore.
            explanation: t.statusExplain,
            badge: s.balancerActive
                // Named, not just "working": on its own in the band a bare
                // state word says nothing about what is doing it.
                ? Pill(
                    t.balancerBadge,
                    color: context.colors.textSecondary,
                    icon: Icons.bolt,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 6),
        RangeInstrument(
          rangeLabel: t.rangeCurrent,
          rangeValue: outlook.nowKm?.toStringAsFixed(0) ?? '--',
          soc: s.soc,
          socLabel: t.soc,
          band: outlook.hasLearned
              ? [
                  if (outlook.nowBandKm case (final low, final high))
                    t.rangeBand(
                      low.toStringAsFixed(0),
                      high.toStringAsFixed(0),
                    ),
                  if (estimator.hasLearned)
                    '${estimator.whPerKm.toStringAsFixed(0)} Wh/km',
                ].join(' · ')
              : t.rangeNoneLearned,
          capacity: '${s.remainingCapacityAh.toStringAsFixed(1)} Ah',
          lowCharge: service.alerts.lowChargeWarn,
          criticalCharge: service.alerts.criticalChargeWarn,
          note: switch (drift) {
            SocDrift.aheadOfCells => t.socNoteAhead,
            SocDrift.behindCells => t.socNoteBehind,
            SocDrift.none => null,
          },
        ),
        // While charging, how long until it is full. Range is the wrong
        // question with a charger plugged in, and "how long do I wait" is the
        // only one anybody is actually asking.
        if (s.isCharging) _chargeEta(context, t, s, service),
        if (s.isCharging || s.chargerPlugged == true)
          _chargerState(context, t, s),
        TelemetryStrip(
          items: [
            TelemetryDatum(
              t.power,
              power.abs() < 999
                  ? power.toStringAsFixed(0)
                  : (power / 1000).toStringAsFixed(2),
              unit: power.abs() < 999 ? 'W' : 'kW',
              color: power.abs() > 5 ? context.colors.cool : null,
            ),
            TelemetryDatum(
              t.packTemperature,
              s.hottestBatteryTemp?.toStringAsFixed(0) ?? '--',
              unit: '°C',
            ),
            TelemetryDatum(
              t.packVoltage,
              s.packVoltage.toStringAsFixed(1),
              unit: 'V',
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: _FullPackRange(outlook: outlook, t: t),
        ),
        _TripStrip(service: service, settings: widget.settings),
        TelemetryStrip(
          size: 28,
          items: [
            TelemetryDatum(
              t.current,
              current.toStringAsFixed(1),
              unit: 'A',
              note: s.isCharging
                  ? t.charging
                  : s.isDischarging
                  ? t.discharging
                  : t.resting,
            ),
            TelemetryDatum(
              t.cellDelta,
              (s.deltaCellVoltage * 1000).round().toString(),
              unit: 'mV',
              color: _deltaColour(s.deltaCellVoltage),
              note: 'min ${s.minCellIndex} · max ${s.maxCellIndex}',
            ),
          ],
        ),
        if (history.length > 3) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Caption(t.power, color: context.colors.textFaint),
                const SizedBox(height: 8),
                Sparkline(
                  values: [
                    for (final x in history.recent(const Duration(minutes: 5)))
                      x.power,
                  ],
                  color: context.colors.textSecondary,
                ),
              ],
            ),
          ),
        ],
        Section(
          title: t.sessionTitle,
          children: [
            // Out and in apart, since the pack connected. One net figure over the
            // reading buffer let a charge cancel a ride, and forgot anything
            // older than the buffer's twenty-odd minutes.
            InfoRow(
              t.sessionEnergy,
              '${history.sessionOutWh.toStringAsFixed(1)} Wh',
              hint: history.sessionInWh >= 0.05 ? null : t.sessionEnergyHint,
            ),
            if (history.sessionInWh >= 0.05)
              InfoRow(
                t.sessionEnergyIn,
                '${history.sessionInWh.toStringAsFixed(1)} Wh',
                hint: t.sessionEnergyHint,
              ),
            InfoRow(
              t.sessionDistance,
              service.trip.isActive
                  ? '${service.trip.distanceKm.toStringAsFixed(2)} km'
                  : t.tripIdle,
              dim: !service.trip.isActive,
            ),
            InfoRow(
              t.sessionWhPerKm,
              service.trip.whPerKm == null
                  ? t.tripIdle
                  : '${service.trip.whPerKm!.toStringAsFixed(1)} Wh/km',
              dim: service.trip.whPerKm == null,
            ),
            InfoRow(t.sessionSamples, '${history.length}', last: true),
          ],
        ),
        Section(
          title: t.packTitle,
          children: [
            InfoRow(
              t.packRemaining,
              t.packRemainingValue(
                s.remainingCapacityAh.toStringAsFixed(1),
                s.nominalCapacityAh.toStringAsFixed(1),
              ),
            ),
            // An ANT keeps no cycle counter. It used to print "null" here.
            InfoRow(
              t.packCycles,
              s.cycleCount == null ? t.notReported : '${s.cycleCount}',
              dim: s.cycleCount == null,
            ),
            InfoRow(
              t.packSoh,
              s.soh == null ? t.notReported : '${s.soh!.toStringAsFixed(0)} %',
              dim: s.soh == null,
            ),
            InfoRow(
              t.packSag,
              history.sagVolts == null
                  ? t.packSagNoBaseline
                  : '${history.sagVolts!.toStringAsFixed(2)} V',
              dim: history.sagVolts == null,
            ),
            InfoRow(
              t.packMosfets,
              '${s.chargeMosfetOn ? t.mosfetChargeOn : t.mosfetChargeOff}, '
              '${s.dischargeMosfetOn ? t.mosfetDischargeOn : t.mosfetDischargeOff}',
              last: true,
            ),
          ],
        ),
      ],
    );
  }

  Color? _deltaColour(double delta) {
    if (delta > 0.10) return context.colors.bad;
    if (delta > 0.04) return context.colors.watch;
    return null;
  }
}

/// The way into trip mode, and a live readout once one is running.
///
/// It sits on the riding screen rather than in a tab of its own because
/// starting a ride is something you do once, at the kerb, not something you go
/// hunting for in a menu.
class _TripStrip extends StatefulWidget {
  const _TripStrip({required this.service, required this.settings});

  final BmsService service;
  final AppSettings settings;

  @override
  State<_TripStrip> createState() => _TripStripState();
}

class _TripStripState extends State<_TripStrip> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(
      const Duration(seconds: 1),
      (_) =>
          mounted &&
              (widget.service.trip.isActive ||
                  widget.service.autoTripWaitingForGps)
          ? setState(() {})
          : null,
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TripScreen(service: widget.service, settings: widget.settings),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppL10n.of(context);
    final trip = widget.service.trip;
    final active = trip.isActive;
    final primary = !active && !widget.service.autoTripWaitingForGps;
    final tone = switch (trip.state) {
      TripState.recording => context.colors.volt,
      TripState.paused => context.colors.watch,
      TripState.idle => context.colors.textSecondary,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: InkWell(
        onTap: _open,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            color: primary ? context.colors.volt : context.colors.surfaceRaised,
            borderRadius: BorderRadius.circular(8),
            // Recording is already said by the volt dot and the words; a
            // volt frame on top was decoration. A pause is a state, so it
            // keeps its amber edge.
            border: Border.all(
              color: trip.state == TripState.paused
                  ? tone.withValues(alpha: 0.45)
                  : context.colors.hairline,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Icon(
                active ? Icons.fiber_manual_record : Icons.route_outlined,
                size: 16,
                color: primary ? context.colors.onVolt : tone,
              ),
              const SizedBox(width: 10),
              if (!active)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        t.tripOpen,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: primary
                              ? context.colors.onVolt
                              : context.colors.textPrimary,
                        ),
                      ),
                      if (widget.service.autoTripWaitingForGps)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            widget.service.autoTripGpsStalled
                                ? t.autoTripRecoveringGps
                                : t.autoTripWaitingGps,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: widget.service.autoTripGpsStalled
                                  ? context.colors.watch
                                  : context.colors.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else ...[
                Expanded(
                  child: Wrap(
                    spacing: 18,
                    runSpacing: 10,
                    children: [
                      _mini(
                        context,
                        '${trip.distanceKm.toStringAsFixed(1)} km',
                        t.tripDistance,
                      ),
                      _mini(
                        context,
                        '${trip.speedKmh.toStringAsFixed(0)} km/h',
                        t.tripSpeed,
                      ),
                      _mini(
                        context,
                        trip.whPerKm == null
                            ? '--'
                            : '${trip.whPerKm!.toStringAsFixed(0)} Wh/km',
                        t.tripConsumption,
                      ),
                    ],
                  ),
                ),
              ],
              Icon(
                Icons.chevron_right,
                size: 18,
                color: primary
                    ? context.colors.onVolt
                    : context.colors.textFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mini(BuildContext context, String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFeatures: AppTheme.tabular,
        ),
      ),
      const SizedBox(height: 1),
      Text(
        label,
        style: TextStyle(fontSize: 10, color: context.colors.textFaint),
      ),
    ],
  );
}

/// What a full pack is worth, in kilometres.
///
/// Kept visually quieter than the remaining range: it is the figure you plan
/// with rather than the one you watch. It refuses to appear as a number until
/// there is a capacity to build it on, because a full-pack range derived from
/// nothing is exactly the sort of confident invention this app is meant not to
/// do.
class _FullPackRange extends StatelessWidget {
  const _FullPackRange({required this.outlook, required this.t});

  final RangeOutlook outlook;
  final AppL10n t;

  @override
  Widget build(BuildContext context) {
    if (!outlook.hasLearned) return const SizedBox.shrink();

    final full = outlook.fullKm;
    if (full == null) {
      return Text(
        outlook.fullNeedsChemistry
            ? t.rangeFullNeedsChemistry
            : t.rangeFullUnknown,
        style: TextStyle(
          fontSize: 12,
          height: 1.35,
          color: context.colors.textFaint,
        ),
      );
    }

    final band = outlook.fullBandKm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(
              t.rangeFull,
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textSecondary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(full.toStringAsFixed(0), style: AppTheme.readout(22)),
                const SizedBox(width: 3),
                Text(
                  'km',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.colors.textSecondary,
                  ),
                ),
                if (band != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    t.rangeFullBand(
                      band.$1.toStringAsFixed(0),
                      band.$2.toStringAsFixed(0),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          outlook.fullFromMeasuredCapacity
              ? t.rangeFullFromMeasured
              : outlook.fullFromBmsConfig
              ? t.rangeFullFromBms
              : t.rangeFullFromAdvert,
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            color: context.colors.textFaint,
          ),
        ),
      ],
    );
  }
}

/// Time until the pack is full, from what is going in right now — or, when
/// the BMS's charge counter has run ahead of the cells, the admission that
/// there is no honest number to give.
Widget _chargeEta(
  BuildContext context,
  AppL10n t,
  BmsSnapshot s,
  BmsService service,
) {
  // Remaining over charge, which reads back the capacity the BMS is
  // configured with. That cancellation makes it useless as a measurement of
  // the cells and exactly right here: the question is how many amp-hours are
  // left to put in, and the charger is filling the battery the BMS thinks it
  // has. Not to be "corrected" to a measured capacity later.
  final capacity = s.remainingCapacityAh > 0 && s.soc > 1
      ? s.remainingCapacityAh / (s.soc / 100)
      : null;
  if (capacity == null) return const SizedBox.shrink();

  // What the counter gets checked against. Both are allowed to be missing —
  // an empty cell list reads as 0 V, which is not a low cell, and the anchor
  // only exists once a settings frame has arrived.
  // The last minute's current, not this frame's: the BMS repeats a value
  // across frames and the charger wanders, and minutes computed off one
  // reading jumped about with it.
  final current =
      ChargeEta.smoothedCurrent(
        service.history.recent(const Duration(seconds: 60)),
      ) ??
      s.current;
  final eta = const ChargeEtaEstimator().estimate(
    current: current,
    soc: s.soc,
    capacityAh: capacity,
    highestCellVolts: s.cellVoltages.isEmpty ? null : s.maxCellVoltage,
    fullAnchor: SocTrust.fullAnchor(
      soc100Volts: service.lastSettings?.soc100Voltage,
      cellOvp: service.lastSettings?.cellOvp,
    ),
  );
  final exact = eta.remaining;
  // No number and no reason to doubt one: nothing to say.
  if (exact == null && !eta.socLooksOptimistic && !eta.nearlyFull) {
    return const SizedBox.shrink();
  }
  final left = exact == null || exact == Duration.zero
      ? exact
      : ChargeEta.rounded(exact);

  final String label;
  if (eta.socLooksOptimistic) {
    // Not "nearly there". At 99 % with the cells still low, the charge the
    // rider reported had two hours to run: "nearly there" is the same wrong
    // promise as "3 min", only vaguer. The subtitle below says why.
    label = t.etaCannotSay;
  } else if (eta.nearlyFull || left == null) {
    // The counter is at the top and the charger is still pushing more than
    // a tapered current: not full, and no minutes left to divide.
    label = t.etaNearlyFull;
  } else if (left == Duration.zero) {
    label = t.etaDone;
  } else if (left.inHours >= 1) {
    label = left.inMinutes % 60 == 0
        ? '${left.inHours} h'
        : '${left.inHours} h ${left.inMinutes % 60} min';
  } else {
    label = '${left.inMinutes} min';
  }
  final hasTime = left != null && left != Duration.zero;

  return Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
    child: Container(
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.colors.hairline),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(Icons.bolt, size: 18, color: context.colors.volt),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Always "about": see [ChargeEta.rounded].
                  hasTime ? '${t.etaFull} $label' : label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textPrimary,
                  ),
                ),
                if (eta.socLooksOptimistic)
                  Text(
                    t.etaCounterAhead,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.colors.textFaint,
                    ),
                  )
                else if (eta.isTapering && hasTime)
                  Text(
                    t.etaTapering,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.colors.textFaint,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// What the BMS itself says about the charge: whether it sees a charger, and
/// the phase it reports. Decoded from every reading and never shown, while
/// the one screen a rider watches during a charge guessed at both from the
/// current alone. Said as the BMS's, and left out where it reports neither.
Widget _chargerState(BuildContext context, AppL10n t, BmsSnapshot s) {
  final parts = [
    if (s.chargerPlugged case final plugged?)
      plugged ? t.nowChargerSeen : t.nowChargerNotSeen,
    if (s.chargeStatusCode case final code?)
      t.nowChargePhase(chargeStatusLabel(t, code)),
  ];
  if (parts.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
    child: Text(
      '${t.nowChargerByBms}: ${parts.join('  ·  ')}',
      style: TextStyle(
        fontSize: 12,
        height: 1.4,
        color: context.colors.textSecondary,
      ),
    ),
  );
}

/// Turns a verdict into a sentence that says why.
String _statusMessage(AppL10n t, PackStatus status) {
  final v = status.value ?? 0;
  return switch (status.reason) {
    PackStatusReason.allClear => t.statusAllClear,
    PackStatusReason.bmsWarning =>
      status.warnings.map((w) => warningLabel(t, w)).join(' · '),
    PackStatusReason.cellSpread =>
      status.health == PackHealth.bad
          ? t.statusSpreadBad(v.toStringAsFixed(3))
          : t.statusSpreadWatch(v.toStringAsFixed(3)),
    PackStatusReason.temperature =>
      status.health == PackHealth.bad
          ? t.statusTempBad(v.toStringAsFixed(1))
          : t.statusTempWatch(v.toStringAsFixed(1)),
    PackStatusReason.bmsHot =>
      status.health == PackHealth.bad
          ? t.statusBmsHotBad(v.toStringAsFixed(1))
          : t.statusBmsHotWatch(v.toStringAsFixed(1)),
  };
}

/// Puts an alert on the screen as well as in the phone's vibration motor.
///
/// The buzz is what reaches you while riding; this is what tells you what the
/// buzz was about when you next look down.
class _AlertBanner extends StatefulWidget {
  const _AlertBanner({
    required this.service,
    required this.settings,
    required this.statusLine,
    required this.statusIsQuiet,
  });

  final BmsService service;
  final AppSettings settings;

  /// The pack's own status line, shown when no alert is, and kept beside an
  /// alert when it has something of its own to say.
  final Widget statusLine;
  final bool statusIsQuiet;

  @override
  State<_AlertBanner> createState() => _AlertBannerState();
}

/// One alert as the banner shows it: the name it is muted under, whether it
/// is the red kind, and its words.
typedef _Shown = ({String key, bool critical, String Function(AppL10n) label});

class _AlertBannerState extends State<_AlertBanner> {
  final List<StreamSubscription<Object?>> _subs = [];
  _Shown? _latest;
  Timer? _clear;

  @override
  void initState() {
    super.initState();
    // Riding alerts, charge alerts and the link going: all three. Only the
    // first used to reach the screen, so a charge finishing or the cells
    // spreading at the top with the app open in hand was a buzz with nothing
    // on screen to say what it was about.
    _subs
      ..add(
        widget.service.rideAlerts.listen(
          (a) => _show((
            key: a.name,
            critical: a.isCritical,
            label: (t) => _label(t, a),
          )),
        ),
      )
      ..add(
        widget.service.chargeAlertStream.listen(
          (a) => _show((
            key: a.name,
            critical: a.isProblem,
            label: (t) => _chargeLabel(t, a),
          )),
        ),
      )
      ..add(
        widget.service.linkLostAlerts.listen(
          (_) => _show((
            key: BmsService.linkLostAlertKey,
            critical: true,
            label: (t) => t.alertLinkLost,
          )),
        ),
      );
  }

  void _show(_Shown alert) {
    if (!mounted) return;
    setState(() => _latest = alert);
    _clear?.cancel();
    // Long enough to be seen at the next glance down, short enough that a
    // stale warning is not still sitting there ten minutes later.
    _clear = Timer(const Duration(minutes: 1), () {
      if (mounted) setState(() => _latest = null);
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _clear?.cancel();
    super.dispose();
  }

  Future<void> _silence(AppL10n t, _Shown alert) async {
    await widget.settings.setAlertMuted(alert.key, true);
    widget.service.mutedAlerts = widget.settings.mutedAlerts;
    if (!mounted) return;
    setState(() => _latest = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(t.alertSilenced)));
  }

  @override
  Widget build(BuildContext context) {
    final alert = _latest;
    if (alert == null) return widget.statusLine;
    final banner = _banner(context, alert);
    if (widget.statusIsQuiet) return banner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [widget.statusLine, banner],
    );
  }

  Widget _banner(BuildContext context, _Shown alert) {
    final t = AppL10n.of(context);
    final tone = alert.critical ? context.colors.bad : context.colors.watch;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tone),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 19, color: tone),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.label(t),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                  // The moment an alert annoys somebody is the moment they
                  // want it gone, and it is the only moment they know exactly
                  // which one it was. Making them find it in a settings list
                  // later is how an app ends up with every alert switched off.
                  GestureDetector(
                    onTap: () => _silence(t, alert),
                    child: Text(
                      t.alertSilence,
                      style: TextStyle(
                        fontSize: 11.5,
                        decoration: TextDecoration.underline,
                        color: tone.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => setState(() => _latest = null),
              icon: Icon(Icons.close, size: 17, color: tone),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  String _label(AppL10n t, RideAlert alert) => switch (alert) {
    RideAlert.bmsFault => t.alertBmsFault,
    RideAlert.cellSpread => t.alertCellSpread,
    RideAlert.temperature => t.alertTemperature,
    RideAlert.bmsHot => t.alertBmsHot,
    RideAlert.lowCharge => t.alertLowCharge,
    RideAlert.criticalCharge => t.alertCriticalCharge,
    RideAlert.cellNearCutoff => t.alertCellNearCutoff,
    RideAlert.nearCurrentLimit => t.alertNearCurrentLimit,
  };

  String _chargeLabel(AppL10n t, ChargeAlert alert) => switch (alert) {
    ChargeAlert.targetReached => t.chargeAlertTargetReached(
      (widget.service.lastSnapshot?.soc ?? 0).toStringAsFixed(0),
    ),
    ChargeAlert.chargeComplete => t.chargeAlertComplete,
    ChargeAlert.hotWhileCharging => t.chargeAlertHot,
    ChargeAlert.spreadAtTop => t.chargeAlertSpread,
  };
}
