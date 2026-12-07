import '../../domain/market/candle.dart';
import '../../domain/market/market_interval.dart';
import '../../domain/market/strategy_assessment.dart';
import '../../domain/market/strategy_candidate_record.dart';
import '../../domain/market/strategy_lifecycle_evaluator.dart';
import 'sqlite_candle_store.dart';

/// Explicit lifecycle timing assumptions for research candidates.
/// These values are not signal-quality or recommendation thresholds.
class StrategyCandidateLifecyclePolicy {
  const StrategyCandidateLifecyclePolicy({
    required this.candidateValidityIntervals,
    required this.maximumDataAgeIntervals,
  });

  final int candidateValidityIntervals;
  final int maximumDataAgeIntervals;

  void validate() {
    if (candidateValidityIntervals < 1 ||
        candidateValidityIntervals > 100 ||
        maximumDataAgeIntervals < 1 ||
        maximumDataAgeIntervals > 20) {
      throw ArgumentError(
        'Candidate validity and data-age intervals are outside safe bounds.',
      );
    }
  }
}

class StrategyCandidateProcessingReport {
  const StrategyCandidateProcessingReport({
    required this.createdCount,
    required this.updatedCount,
    required this.finalizedCount,
    required this.activeCount,
  });

  final int createdCount;
  final int updatedCount;
  final int finalizedCount;
  final int activeCount;
}

/// Connects completed execution candles to the durable SQLite candidate log.
/// It never publishes a recommendation or sends a trading order.
class StrategyCandidateLifecycleService {
  StrategyCandidateLifecycleService({
    required this.store,
    required this.policy,
    StrategyLifecycleEvaluator evaluator = const StrategyLifecycleEvaluator(),
  }) : _evaluator = evaluator {
    policy.validate();
  }

  final SqliteCandleStore store;
  final StrategyCandidateLifecyclePolicy policy;
  final StrategyLifecycleEvaluator _evaluator;

  Future<StrategyCandidateProcessingReport> processClosedCandle({
    required Candle candle,
    required String symbol,
    required String instrumentId,
    required String sourceId,
    required Iterable<StrategyAssessment> assessments,
    required DateTime nowUtc,
  }) async {
    if (!candle.isClosed) {
      throw ArgumentError('Candidate processing requires a closed candle.');
    }
    if (candle.symbol != symbol ||
        candle.instrumentId != instrumentId ||
        candle.sourceId != sourceId) {
      throw ArgumentError('Candle market identity does not match the request.');
    }
    candle.validate();

    final now = nowUtc.toUtc();
    final closedAt = candle.closeTimeUtc;
    if (closedAt.isAfter(now)) {
      throw ArgumentError(
        'The closed candle timestamp is ahead of the source clock.',
      );
    }

    final submittedAssessments = assessments.toList(growable: false);
    for (final assessment in submittedAssessments) {
      if (assessment.interval != candle.interval) {
        throw ArgumentError(
          'Every submitted assessment must use the candle execution interval.',
        );
      }
    }

    final maximumDataAge = _scaledDuration(
      candle.interval.duration,
      policy.maximumDataAgeIntervals,
    );
    final validity = _scaledDuration(
      candle.interval.duration,
      policy.candidateValidityIntervals,
    );

    final active = await store.loadActiveStrategyCandidates(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: candle.interval,
    );

    var updatedCount = 0;
    var finalizedCount = 0;
    for (final candidate in active) {
      // A candidate cannot react to its creation candle or an older replayed
      // event that arrives after a newer one.
      if (!closedAt.isAfter(candidate.createdAt) ||
          (candidate.latestClosedCandleAt != null &&
              closedAt.isBefore(candidate.latestClosedCandleAt!))) {
        continue;
      }

      final result = _evaluator.evaluateClosedCandle(
        assessment: candidate.toAssessment(),
        candle: candle,
        expectedInstrumentId: instrumentId,
        expectedSourceId: sourceId,
        candidateCreatedAt: candidate.createdAt,
        validUntil: candidate.validUntil,
        now: now,
        previousStatus: candidate.status,
        entryReachedAt: candidate.entryReachedAt,
        previouslyReachedTargetMultipleR: candidate.reachedTarget?.multipleR,
        maximumDataAge: maximumDataAge,
      );
      if (result.status == StrategyLifecycleStatus.invalidInput ||
          result.status == StrategyLifecycleStatus.notCandidate) {
        throw StateError(
          'Candidate ${candidate.candidateId} could not be evaluated safely: ${result.reason}',
        );
      }

      final applied = await store.applyStrategyCandidateLifecycle(
        candidateId: candidate.candidateId,
        result: result,
      );
      if (!applied) continue;
      updatedCount++;

      final highestReachedR =
          result.reachedTarget?.multipleR ?? candidate.reachedTarget?.multipleR;
      final allTargetsReached =
          result.status == StrategyLifecycleStatus.targetReached &&
              candidate.targets.isNotEmpty &&
              highestReachedR != null &&
              highestReachedR >= candidate.targets.last.multipleR;
      final terminalOutcome =
          result.status == StrategyLifecycleStatus.stopped ||
              result.status == StrategyLifecycleStatus.invalidated ||
              result.status == StrategyLifecycleStatus.expired;

      if (terminalOutcome || allTargetsReached) {
        final finalized = await store.finalizeStrategyCandidateEvaluation(
          candidateId: candidate.candidateId,
          evaluatedAt: now,
          reason: allTargetsReached
              ? 'تم بلوغ جميع الأهداف المخططة وإغلاق التقييم.'
              : 'أُغلقت دورة الفكرة بعد تسجيل الحالة النهائية.',
        );
        if (finalized) finalizedCount++;
      }
    }

    final candleAge = now.difference(closedAt);
    final candleIsFresh =
        !candleAge.isNegative && candleAge <= maximumDataAge;
    var createdCount = 0;
    if (candleIsFresh) {
      for (final assessment in submittedAssessments) {
        if (!assessment.isCandidate ||
            assessment.status != StrategyAssessmentStatus.monitoring) {
          continue;
        }

        final candidateId = _candidateId(
          instrumentId: instrumentId,
          sourceId: sourceId,
          strategy: assessment.strategy,
          interval: candle.interval,
          createdAt: closedAt,
        );
        final created = await store.saveStrategyCandidate(
          candidateId: candidateId,
          symbol: symbol,
          instrumentId: instrumentId,
          sourceId: sourceId,
          assessment: assessment,
          createdAt: closedAt,
          validUntil: closedAt.add(validity),
        );
        if (created) createdCount++;
      }
    }

    final stillActive = await store.loadActiveStrategyCandidates(
      instrumentId: instrumentId,
      sourceId: sourceId,
      interval: candle.interval,
    );
    return StrategyCandidateProcessingReport(
      createdCount: createdCount,
      updatedCount: updatedCount,
      finalizedCount: finalizedCount,
      activeCount: stillActive.length,
    );
  }

  static String _candidateId({
    required String instrumentId,
    required String sourceId,
    required BaselineStrategyKind strategy,
    required MarketInterval interval,
    required DateTime createdAt,
  }) {
    return '$instrumentId|$sourceId|${strategy.name}|'
        '${interval.exchangeCode}|${createdAt.millisecondsSinceEpoch}';
  }

  static Duration _scaledDuration(Duration value, int multiplier) {
    return Duration(microseconds: value.inMicroseconds * multiplier);
  }
}
