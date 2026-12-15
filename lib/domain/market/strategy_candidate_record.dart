import 'dart:convert';

import 'market_interval.dart';
import 'strategy_assessment.dart';
import 'strategy_lifecycle_evaluator.dart';

enum StrategyCandidateEventType {
  created,
  lifecycleTransition,
  entryReached,
  targetProgress,
  evaluationCompleted,
}

class StrategyCandidateRecord {
  StrategyCandidateRecord({
    required this.candidateId,
    required this.symbol,
    required this.instrumentId,
    required this.sourceId,
    required this.strategy,
    required this.interval,
    required this.direction,
    required this.status,
    required this.createdAt,
    required this.validUntil,
    required this.updatedAt,
    required this.referenceEntryPrice,
    required this.entryZoneLowerBound,
    required this.entryZoneUpperBound,
    required this.stopLoss,
    required this.riskDistance,
    required this.riskDistanceAtr,
    required Iterable<StrategyPriceTarget> targets,
    required Iterable<String> evidence,
    required this.reason,
    this.lastEvaluatedAt,
    this.latestClosedCandleAt,
    this.entryReachedAt,
    this.outcomeStatus,
    this.latestPrice,
    this.reachedTarget,
  })  : targets = List.unmodifiable(targets),
        evidence = List.unmodifiable(evidence);

  final String candidateId;
  final String symbol;
  final String instrumentId;
  final String sourceId;
  final BaselineStrategyKind strategy;
  final MarketInterval interval;
  final StrategyDirection direction;
  final StrategyLifecycleStatus status;
  final DateTime createdAt;
  final DateTime validUntil;
  final DateTime updatedAt;
  final DateTime? lastEvaluatedAt;
  final DateTime? latestClosedCandleAt;
  final DateTime? entryReachedAt;
  final StrategyLifecycleStatus? outcomeStatus;
  final double referenceEntryPrice;
  final double entryZoneLowerBound;
  final double entryZoneUpperBound;
  final double stopLoss;
  final double riskDistance;
  final double riskDistanceAtr;
  final List<StrategyPriceTarget> targets;
  final List<String> evidence;
  final String reason;
  final double? latestPrice;
  final StrategyPriceTarget? reachedTarget;

  StrategyAssessment toAssessment() {
    return StrategyAssessment(
      strategy: strategy,
      interval: interval,
      direction: direction,
      status: StrategyAssessmentStatus.monitoring,
      reason: reason,
      evidence: evidence,
      pricePlan: StrategyPricePlan(
        referenceEntryPrice: referenceEntryPrice,
        stopLoss: stopLoss,
        riskDistance: riskDistance,
        riskDistanceAtr: riskDistanceAtr,
        targets: targets,
        entryZoneLowerBound: entryZoneLowerBound,
        entryZoneUpperBound: entryZoneUpperBound,
      ),
    );
  }

  factory StrategyCandidateRecord.fromDatabaseMap(
    Map<String, Object?> row,
  ) {
    final rawTargets = jsonDecode(row['targets_json']! as String);
    final rawEvidence = jsonDecode(row['evidence_json']! as String);
    if (rawTargets is! List || rawEvidence is! List) {
      throw const FormatException('Stored strategy candidate JSON is invalid.');
    }

    final targets = <StrategyPriceTarget>[];
    for (final item in rawTargets) {
      if (item is! Map) {
        throw const FormatException('Stored candidate target is invalid.');
      }
      final target = Map<String, dynamic>.from(item);
      final multipleR = target['multiple_r'];
      final price = target['price'];
      if (multipleR is! num || price is! num) {
        throw const FormatException('Stored candidate target is incomplete.');
      }
      targets.add(
        StrategyPriceTarget(
          multipleR: multipleR.toDouble(),
          price: price.toDouble(),
        ),
      );
    }
    if (rawEvidence.any((value) => value is! String)) {
      throw const FormatException('Stored candidate evidence is invalid.');
    }

    final reachedMultiple = row['reached_target_multiple_r'] as num?;
    final reachedPrice = row['reached_target_price'] as num?;
    final reachedTarget = reachedMultiple == null || reachedPrice == null
        ? null
        : StrategyPriceTarget(
            multipleR: reachedMultiple.toDouble(),
            price: reachedPrice.toDouble(),
          );

    return StrategyCandidateRecord(
      candidateId: row['candidate_id']! as String,
      symbol: row['symbol']! as String,
      instrumentId: row['instrument_id']! as String,
      sourceId: row['source_id']! as String,
      strategy: BaselineStrategyKind.values.byName(
        row['strategy_code']! as String,
      ),
      interval: MarketInterval.fromExchangeCode(
        row['interval_code']! as String,
      ),
      direction: StrategyDirection.values.byName(
        row['direction']! as String,
      ),
      status: StrategyLifecycleStatus.values.byName(
        row['candidate_status']! as String,
      ),
      createdAt: _utcDate(row['created_at_ms']),
      validUntil: _utcDate(row['valid_until_ms']),
      updatedAt: _utcDate(row['updated_at_ms']),
      lastEvaluatedAt: row['last_evaluated_at_ms'] == null
          ? null
          : _utcDate(row['last_evaluated_at_ms']),
      latestClosedCandleAt: row['latest_closed_candle_at_ms'] == null
          ? null
          : _utcDate(row['latest_closed_candle_at_ms']),
      entryReachedAt: row['entry_reached_at_ms'] == null
          ? null
          : _utcDate(row['entry_reached_at_ms']),
      outcomeStatus: row['outcome_status'] == null
          ? null
          : StrategyLifecycleStatus.values.byName(
              row['outcome_status']! as String,
            ),
      referenceEntryPrice:
          (row['reference_entry_price']! as num).toDouble(),
      entryZoneLowerBound:
          (row['entry_zone_lower_bound']! as num).toDouble(),
      entryZoneUpperBound:
          (row['entry_zone_upper_bound']! as num).toDouble(),
      stopLoss: (row['stop_loss']! as num).toDouble(),
      riskDistance: (row['risk_distance']! as num).toDouble(),
      riskDistanceAtr: (row['risk_distance_atr']! as num).toDouble(),
      targets: targets,
      evidence: rawEvidence.cast<String>(),
      reason: row['reason']! as String,
      latestPrice: (row['latest_price'] as num?)?.toDouble(),
      reachedTarget: reachedTarget,
    );
  }
}

class StrategyCandidateLifecycleEvent {
  const StrategyCandidateLifecycleEvent({
    required this.eventId,
    required this.candidateId,
    required this.type,
    required this.toStatus,
    required this.evaluatedAt,
    required this.reason,
    this.fromStatus,
    this.latestPrice,
    this.latestClosedCandleAt,
    this.reachedTarget,
  });

  final int eventId;
  final String candidateId;
  final StrategyCandidateEventType type;
  final StrategyLifecycleStatus? fromStatus;
  final StrategyLifecycleStatus toStatus;
  final DateTime evaluatedAt;
  final double? latestPrice;
  final DateTime? latestClosedCandleAt;
  final String reason;
  final StrategyPriceTarget? reachedTarget;

  factory StrategyCandidateLifecycleEvent.fromDatabaseMap(
    Map<String, Object?> row,
  ) {
    final reachedMultiple = row['reached_target_multiple_r'] as num?;
    final reachedPrice = row['reached_target_price'] as num?;
    return StrategyCandidateLifecycleEvent(
      eventId: (row['event_id']! as num).toInt(),
      candidateId: row['candidate_id']! as String,
      type: StrategyCandidateEventType.values.byName(
        row['event_type']! as String,
      ),
      fromStatus: row['from_status'] == null
          ? null
          : StrategyLifecycleStatus.values.byName(
              row['from_status']! as String,
            ),
      toStatus: StrategyLifecycleStatus.values.byName(
        row['to_status']! as String,
      ),
      evaluatedAt: _utcDate(row['evaluated_at_ms']),
      latestPrice: (row['latest_price'] as num?)?.toDouble(),
      latestClosedCandleAt: row['latest_closed_candle_at_ms'] == null
          ? null
          : _utcDate(row['latest_closed_candle_at_ms']),
      reason: row['reason']! as String,
      reachedTarget: reachedMultiple == null || reachedPrice == null
          ? null
          : StrategyPriceTarget(
              multipleR: reachedMultiple.toDouble(),
              price: reachedPrice.toDouble(),
            ),
    );
  }
}

DateTime _utcDate(Object? value) {
  if (value is! num) {
    throw const FormatException('Stored candidate timestamp is invalid.');
  }
  return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
}
