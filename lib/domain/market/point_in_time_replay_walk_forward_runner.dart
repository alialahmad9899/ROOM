import 'candle.dart';
import 'market_interval.dart';
import 'point_in_time_replay_entry_simulator.dart';
import 'point_in_time_replay_frame.dart';
import 'point_in_time_replay_portfolio_runner.dart';
import 'point_in_time_replay_research_evaluator.dart';
import 'point_in_time_replay_runner.dart';
import 'point_in_time_replay_trade_simulator.dart';
import 'strategy_risk_engine.dart';

class ReplayWalkForwardFoldReport {
  const ReplayWalkForwardFoldReport({
    required this.foldIndex,
    required this.fold,
    required this.decisionCount,
    required this.metrics,
    required this.pendingCandidateAtEnd,
    required this.openPositionAtEnd,
    required this.ambiguousSignalCount,
    this.benchmarkUnavailableReason,
  });

  final int foldIndex;
  final ReplayWalkForwardFold fold;
  final int decisionCount;
  final ReplayResearchMetrics metrics;
  final bool pendingCandidateAtEnd;
  final bool openPositionAtEnd;
  final int ambiguousSignalCount;
  final String? benchmarkUnavailableReason;
}

class ReplayUntouchedTestReport {
  const ReplayUntouchedTestReport({
    required this.startIndex,
    required this.endIndexExclusive,
    required this.decisionCount,
    required this.metrics,
    required this.pendingCandidateAtEnd,
    required this.openPositionAtEnd,
    required this.ambiguousSignalCount,
    this.benchmarkUnavailableReason,
  });

  final int startIndex;
  final int endIndexExclusive;
  final int decisionCount;
  final ReplayResearchMetrics metrics;
  final bool pendingCandidateAtEnd;
  final bool openPositionAtEnd;
  final int ambiguousSignalCount;
  final String? benchmarkUnavailableReason;
}

/// Actual time-separated replay evaluation.
///
/// Each validation fold gets an independent portfolio reset to the supplied
/// initial equity. The final untouched range is executed separately and is
/// never included in the validation-fold metrics.
///
/// The current baseline strategies are deterministic and are not fitted or
/// retuned by this runner. Training ranges are recorded as chronological
/// context for future model fitting; this class does not claim that a training
/// or parameter-optimization phase has occurred.
class ReplayWalkForwardStudyReport {
  ReplayWalkForwardStudyReport({
    required this.plan,
    required Iterable<ReplayWalkForwardFoldReport> validationFolds,
    required this.untouchedTest,
  }) : validationFolds = List.unmodifiable(validationFolds);

  final ReplayWalkForwardPlan plan;
  final List<ReplayWalkForwardFoldReport> validationFolds;
  final ReplayUntouchedTestReport untouchedTest;

  bool get strategyParametersRefit => false;
  bool get publicationEligible => false;

  int get profitableValidationFoldCount => validationFolds
      .where((fold) => fold.metrics.netReturnPercent > 0)
      .length;

  double? get averageValidationReturnPercent {
    if (validationFolds.isEmpty) return null;
    return validationFolds
            .map((fold) => fold.metrics.netReturnPercent)
            .fold<double>(0, (total, value) => total + value) /
        validationFolds.length;
  }

  double? get worstValidationReturnPercent {
    if (validationFolds.isEmpty) return null;
    var worst = validationFolds.first.metrics.netReturnPercent;
    for (final fold in validationFolds.skip(1)) {
      if (fold.metrics.netReturnPercent < worst) {
        worst = fold.metrics.netReturnPercent;
      }
    }
    return worst;
  }
}

class _ReplayWindowEvaluation {
  const _ReplayWindowEvaluation({
    required this.metrics,
    required this.pendingCandidateAtEnd,
    required this.openPositionAtEnd,
    required this.ambiguousSignalCount,
    this.benchmarkUnavailableReason,
  });

  final ReplayResearchMetrics metrics;
  final bool pendingCandidateAtEnd;
  final bool openPositionAtEnd;
  final int ambiguousSignalCount;
  final String? benchmarkUnavailableReason;
}

/// Executes the validation folds and the reserved untouched test using the
/// same point-in-time portfolio and cost assumptions.
///
/// A buy-and-hold benchmark is created for each window from the first eligible
/// bar open after the window start and the last closed bar available by its
/// final decision time. If that benchmark interval has no usable bars, the
/// report records why the comparison is unavailable instead of inventing a
/// benchmark price.
class ReplayWalkForwardStudyRunner {
  ReplayWalkForwardStudyRunner({
    this.frameBuilder = const PointInTimeReplayFrameBuilder(),
    PointInTimeReplayPortfolioRunner? portfolioRunner,
    this.researchEvaluator = const ReplayResearchEvaluator(),
  }) : portfolioRunner =
            portfolioRunner ?? PointInTimeReplayPortfolioRunner();

  final PointInTimeReplayFrameBuilder frameBuilder;
  final PointInTimeReplayPortfolioRunner portfolioRunner;
  final ReplayResearchEvaluator researchEvaluator;

  ReplayWalkForwardStudyReport run({
    required ReplayWalkForwardPlan plan,
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required Iterable<PointInTimeReplayDecision> decisions,
    required Duration availabilityDelay,
    required Duration maximumEntryWait,
    required ReplayExecutionAssumptions execution,
    required double initialEquityQuote,
    required StrategyPositionRiskPolicy positionPolicy,
    required List<double> targetExitPercentages,
    MarketInterval benchmarkInterval = MarketInterval.fifteenMinutes,
    int bootstrapSamples = 2000,
    int randomSeed = 42,
  }) {
    if (instrumentId.trim().isEmpty || sourceId.trim().isEmpty) {
      throw ArgumentError('Instrument and source identifiers are required.');
    }
    if (availabilityDelay.isNegative ||
        maximumEntryWait <= Duration.zero ||
        !initialEquityQuote.isFinite ||
        initialEquityQuote <= 0 ||
        bootstrapSamples < 100) {
      throw ArgumentError('Walk-forward study configuration is invalid.');
    }

    final points = decisions.toList(growable: false);
    _validatePlanAndDecisions(plan, points);

    // Materialize each archive iterable once. The same historical archive is
    // replayed repeatedly, so single-use iterables must not silently exhaust.
    final archive = Map<MarketInterval, Iterable<Candle>>.unmodifiable({
      for (final entry in candlesByInterval.entries)
        entry.key: List<Candle>.unmodifiable(entry.value),
    });
    final allocations = List<double>.unmodifiable(targetExitPercentages);

    final validationReports = <ReplayWalkForwardFoldReport>[];
    for (var index = 0; index < plan.folds.length; index++) {
      final fold = plan.folds[index];
      final evaluation = _evaluateWindow(
        instrumentId: instrumentId,
        sourceId: sourceId,
        archive: archive,
        points: points,
        startIndex: fold.validationStartIndex,
        endIndexExclusive: fold.validationEndIndexExclusive,
        availabilityDelay: availabilityDelay,
        maximumEntryWait: maximumEntryWait,
        execution: execution,
        initialEquityQuote: initialEquityQuote,
        positionPolicy: positionPolicy,
        targetExitPercentages: allocations,
        benchmarkInterval: benchmarkInterval,
        bootstrapSamples: bootstrapSamples,
        randomSeed: randomSeed + index,
      );
      validationReports.add(
        ReplayWalkForwardFoldReport(
          foldIndex: index,
          fold: fold,
          decisionCount:
              fold.validationEndIndexExclusive - fold.validationStartIndex,
          metrics: evaluation.metrics,
          pendingCandidateAtEnd: evaluation.pendingCandidateAtEnd,
          openPositionAtEnd: evaluation.openPositionAtEnd,
          ambiguousSignalCount: evaluation.ambiguousSignalCount,
          benchmarkUnavailableReason: evaluation.benchmarkUnavailableReason,
        ),
      );
    }

    // The untouched range is run once after all validation windows, and its
    // metrics remain separate from validation.
    final untouched = _evaluateWindow(
      instrumentId: instrumentId,
      sourceId: sourceId,
      archive: archive,
      points: points,
      startIndex: plan.untouchedTestStartIndex,
      endIndexExclusive: plan.untouchedTestEndIndexExclusive,
      availabilityDelay: availabilityDelay,
      maximumEntryWait: maximumEntryWait,
      execution: execution,
      initialEquityQuote: initialEquityQuote,
      positionPolicy: positionPolicy,
      targetExitPercentages: allocations,
      benchmarkInterval: benchmarkInterval,
      bootstrapSamples: bootstrapSamples,
      randomSeed: randomSeed + plan.folds.length + 1,
    );

    return ReplayWalkForwardStudyReport(
      plan: plan,
      validationFolds: validationReports,
      untouchedTest: ReplayUntouchedTestReport(
        startIndex: plan.untouchedTestStartIndex,
        endIndexExclusive: plan.untouchedTestEndIndexExclusive,
        decisionCount: plan.untouchedTestEndIndexExclusive -
            plan.untouchedTestStartIndex,
        metrics: untouched.metrics,
        pendingCandidateAtEnd: untouched.pendingCandidateAtEnd,
        openPositionAtEnd: untouched.openPositionAtEnd,
        ambiguousSignalCount: untouched.ambiguousSignalCount,
        benchmarkUnavailableReason: untouched.benchmarkUnavailableReason,
      ),
    );
  }

  _ReplayWindowEvaluation _evaluateWindow({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> archive,
    required List<PointInTimeReplayDecision> points,
    required int startIndex,
    required int endIndexExclusive,
    required Duration availabilityDelay,
    required Duration maximumEntryWait,
    required ReplayExecutionAssumptions execution,
    required double initialEquityQuote,
    required StrategyPositionRiskPolicy positionPolicy,
    required List<double> targetExitPercentages,
    required MarketInterval benchmarkInterval,
    required int bootstrapSamples,
    required int randomSeed,
  }) {
    final windowPoints = points.sublist(startIndex, endIndexExclusive);
    final steps = portfolioRunner
        .run(
          instrumentId: instrumentId,
          sourceId: sourceId,
          candlesByInterval: archive,
          decisions: windowPoints,
          availabilityDelay: availabilityDelay,
          maximumEntryWait: maximumEntryWait,
          execution: execution,
          initialEquityQuote: initialEquityQuote,
          positionPolicy: positionPolicy,
          targetExitPercentages: targetExitPercentages,
        )
        .toList(growable: false);

    final trades = <PointInTimeReplayTradeResult>[];
    PointInTimeReplayTradeResult? openPositionAtEnd;
    for (final step in steps) {
      final completed = step.completedTrade;
      if (completed != null) {
        trades.add(completed);
        openPositionAtEnd = null;
      }

      final update = step.tradeUpdate;
      if (update?.status == ReplayTradeStatus.open) {
        openPositionAtEnd = update;
      }
    }
    if (openPositionAtEnd != null) {
      trades.add(openPositionAtEnd);
    }

    final benchmark = _benchmarkForWindow(
      instrumentId: instrumentId,
      sourceId: sourceId,
      archive: archive,
      startDecision: windowPoints.first.decisionTimeUtc,
      endDecision: windowPoints.last.decisionTimeUtc,
      availabilityDelay: availabilityDelay,
      execution: execution,
      interval: benchmarkInterval,
    );
    final equityCurve = steps.map(
      (step) => ReplayEquityObservation(
        atUtc: step.decisionTimeUtc,
        equityQuote: step.equityQuote,
      ),
    );
    final metrics = researchEvaluator.evaluate(
      trades: trades,
      initialEquityQuote: initialEquityQuote,
      benchmark: benchmark.benchmark,
      bootstrapSamples: bootstrapSamples,
      randomSeed: randomSeed,
      equityObservations: equityCurve,
    );
    final lastStep = steps.last;

    return _ReplayWindowEvaluation(
      metrics: metrics,
      pendingCandidateAtEnd:
          lastStep.activeStrategy != null && !lastStep.hasOpenPosition,
      openPositionAtEnd: lastStep.hasOpenPosition,
      ambiguousSignalCount: lastStep.ambiguousSignalCount,
      benchmarkUnavailableReason: benchmark.unavailableReason,
    );
  }

  ({ReplayBuyAndHoldBenchmark? benchmark, String? unavailableReason})
      _benchmarkForWindow({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> archive,
    required DateTime startDecision,
    required DateTime endDecision,
    required Duration availabilityDelay,
    required ReplayExecutionAssumptions execution,
    required MarketInterval interval,
  }) {
    final frame = frameBuilder.build(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: archive,
      decisionTimeUtc: endDecision,
      availabilityDelay: availabilityDelay,
    );
    final delayMs =
        (execution.executionDelay.inMicroseconds + 999) ~/ 1000;
    final afterStartMs = startDecision.millisecondsSinceEpoch +
        (delayMs > 0 ? delayMs : 1);
    final eligible = frame
        .candlesFor(interval)
        .where((candle) => candle.openTimeMs >= afterStartMs)
        .toList(growable: false);
    if (eligible.isEmpty) {
      return (
        benchmark: null,
        unavailableReason:
            'لا توجد شمعة مغلقة مؤهلة لبناء مقارنة Buy-and-Hold ضمن هذه النافذة.',
      );
    }

    final first = eligible.first;
    final last = eligible.last;
    if (last.closeTimeMs < first.openTimeMs) {
      return (
        benchmark: null,
        unavailableReason:
            'مدى الشموع المتاح غير كافٍ لبناء مقارنة Buy-and-Hold.',
      );
    }

    return (
      benchmark: ReplayBuyAndHoldBenchmark(
        label: 'Buy and hold benchmark',
        startPrice: first.open,
        endPrice: last.close,
        feeBasisPointsPerSide: execution.feeBasisPointsPerSide,
        slippageBasisPointsPerSide: execution.slippageBasisPointsPerSide,
      ),
      unavailableReason: null,
    );
  }

  void _validatePlanAndDecisions(
    ReplayWalkForwardPlan plan,
    List<PointInTimeReplayDecision> points,
  ) {
    if (points.length != plan.totalDecisionPoints ||
        plan.untouchedTestStartIndex < 0 ||
        plan.untouchedTestEndIndexExclusive != points.length ||
        plan.untouchedTestStartIndex >= plan.untouchedTestEndIndexExclusive ||
        plan.folds.isEmpty) {
      throw ArgumentError(
        'Walk-forward plan boundaries do not match the supplied decisions.',
      );
    }

    DateTime? previousTime;
    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      if (point.index != index ||
          !point.decisionTimeUtc.isUtc ||
          (previousTime != null &&
              !point.decisionTimeUtc.isAfter(previousTime))) {
        throw ArgumentError(
          'Replay decisions must have matching indexes and strictly increasing UTC times.',
        );
      }
      previousTime = point.decisionTimeUtc;
    }

    var previousValidationEnd = 0;
    for (final fold in plan.folds) {
      if (fold.trainingStartIndex < 0 ||
          fold.trainingEndIndexExclusive > fold.validationStartIndex ||
          fold.trainingStartIndex >= fold.trainingEndIndexExclusive ||
          fold.validationStartIndex < previousValidationEnd ||
          fold.validationEndIndexExclusive <= fold.validationStartIndex ||
          fold.validationEndIndexExclusive > plan.untouchedTestStartIndex) {
        throw ArgumentError(
          'Walk-forward folds overlap or contain invalid chronological ranges.',
        );
      }
      previousValidationEnd = fold.validationEndIndexExclusive;
    }
    if (previousValidationEnd > plan.untouchedTestStartIndex) {
      throw ArgumentError('Validation data overlaps the untouched test.');
    }
  }
}
