import 'dart:math';

import 'point_in_time_replay_trade_simulator.dart';

class ReplayWalkForwardFold {
  const ReplayWalkForwardFold({
    required this.trainingStartIndex,
    required this.trainingEndIndexExclusive,
    required this.validationStartIndex,
    required this.validationEndIndexExclusive,
  });

  final int trainingStartIndex;
  final int trainingEndIndexExclusive;
  final int validationStartIndex;
  final int validationEndIndexExclusive;
}

/// Expanding-window walk-forward plan with a final untouched holdout section.
///
/// All ranges are zero-based and end-exclusive. The untouched test begins
/// after every training/validation fold and is never part of a fold.
class ReplayWalkForwardPlan {
  ReplayWalkForwardPlan._({
    required this.totalDecisionPoints,
    required this.untouchedTestStartIndex,
    required this.untouchedTestEndIndexExclusive,
    required Iterable<ReplayWalkForwardFold> folds,
  }) : folds = List.unmodifiable(folds);

  final int totalDecisionPoints;
  final int untouchedTestStartIndex;
  final int untouchedTestEndIndexExclusive;
  final List<ReplayWalkForwardFold> folds;

  factory ReplayWalkForwardPlan.build({
    required int totalDecisionPoints,
    required double initialTrainingFraction,
    required double validationFraction,
    required double stepFraction,
    required double untouchedTestFraction,
  }) {
    if (totalDecisionPoints < 10) {
      throw ArgumentError.value(
        totalDecisionPoints,
        'totalDecisionPoints',
        'At least ten decision points are required.',
      );
    }
    for (final entry in {
      'initialTrainingFraction': initialTrainingFraction,
      'validationFraction': validationFraction,
      'stepFraction': stepFraction,
      'untouchedTestFraction': untouchedTestFraction,
    }.entries) {
      if (!entry.value.isFinite ||
          entry.value <= 0 ||
          entry.value >= 1) {
        throw ArgumentError.value(entry.value, entry.key);
      }
    }

    final testStart =
        (totalDecisionPoints * (1 - untouchedTestFraction)).floor();
    final testSize = totalDecisionPoints - testStart;
    final initialTrain =
        (totalDecisionPoints * initialTrainingFraction).floor();
    final validationSize =
        (totalDecisionPoints * validationFraction).floor();
    final stepSize = (totalDecisionPoints * stepFraction).floor();

    if (initialTrain < 2 ||
        validationSize < 2 ||
        stepSize < validationSize ||
        testSize < 2 ||
        initialTrain + validationSize > testStart) {
      throw ArgumentError(
        'The supplied fractions must create non-overlapping validation windows '
        'and leave enough chronological data for training and an untouched test.',
      );
    }

    final folds = <ReplayWalkForwardFold>[];
    var trainingEnd = initialTrain;
    while (trainingEnd + validationSize <= testStart) {
      folds.add(
        ReplayWalkForwardFold(
          trainingStartIndex: 0,
          trainingEndIndexExclusive: trainingEnd,
          validationStartIndex: trainingEnd,
          validationEndIndexExclusive: trainingEnd + validationSize,
        ),
      );
      trainingEnd += stepSize;
    }
    if (folds.isEmpty) {
      throw ArgumentError(
        'The supplied fractions do not create a walk-forward fold.',
      );
    }

    return ReplayWalkForwardPlan._(
      totalDecisionPoints: totalDecisionPoints,
      untouchedTestStartIndex: testStart,
      untouchedTestEndIndexExclusive: totalDecisionPoints,
      folds: folds,
    );
  }
}

/// One mark-to-market quote-equity observation at a historical decision time.
class ReplayEquityObservation {
  const ReplayEquityObservation({
    required this.atUtc,
    required this.equityQuote,
  });

  final DateTime atUtc;
  final double equityQuote;
}

class ReplayConfidenceInterval {
  const ReplayConfidenceInterval({
    required this.lower,
    required this.upper,
    required this.confidenceLevel,
    required this.sampleCount,
  });

  final double lower;
  final double upper;
  final double confidenceLevel;
  final int sampleCount;
}

class ReplayBuyAndHoldBenchmark {
  ReplayBuyAndHoldBenchmark({
    required this.label,
    required this.startPrice,
    required this.endPrice,
    required this.feeBasisPointsPerSide,
    required this.slippageBasisPointsPerSide,
  }) {
    if (label.trim().isEmpty ||
        !_isPositiveFinite(startPrice) ||
        !_isPositiveFinite(endPrice) ||
        !_isValidBasisPoints(feeBasisPointsPerSide) ||
        !_isValidBasisPoints(slippageBasisPointsPerSide)) {
      throw ArgumentError('Buy-and-hold benchmark inputs are invalid.');
    }
  }

  final String label;
  final double startPrice;
  final double endPrice;
  final double feeBasisPointsPerSide;
  final double slippageBasisPointsPerSide;

  ReplayBenchmarkResult evaluate(double initialEquityQuote) {
    if (!_isPositiveFinite(initialEquityQuote)) {
      throw ArgumentError.value(initialEquityQuote, 'initialEquityQuote');
    }
    final feeRate = feeBasisPointsPerSide / 10000;
    final slippageRate = slippageBasisPointsPerSide / 10000;
    final entryFill = startPrice * (1 + slippageRate);
    final quantity = initialEquityQuote / (entryFill * (1 + feeRate));
    final exitFill = endPrice * (1 - slippageRate);
    final exitFee = quantity * exitFill * feeRate;
    final endingEquity = quantity * exitFill - exitFee;
    final netPnl = endingEquity - initialEquityQuote;
    return ReplayBenchmarkResult(
      label: label,
      initialEquityQuote: initialEquityQuote,
      endingEquityQuote: endingEquity,
      netPnlQuote: netPnl,
      returnPercent: netPnl / initialEquityQuote * 100,
      quantity: quantity,
      entryFillPrice: entryFill,
      exitFillPrice: exitFill,
      entryFeeQuote: quantity * entryFill * feeRate,
      exitFeeQuote: exitFee,
    );
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;

  bool _isValidBasisPoints(double value) =>
      value.isFinite && value >= 0 && value < 10000;
}

class ReplayBenchmarkResult {
  const ReplayBenchmarkResult({
    required this.label,
    required this.initialEquityQuote,
    required this.endingEquityQuote,
    required this.netPnlQuote,
    required this.returnPercent,
    required this.quantity,
    required this.entryFillPrice,
    required this.exitFillPrice,
    required this.entryFeeQuote,
    required this.exitFeeQuote,
  });

  final String label;
  final double initialEquityQuote;
  final double endingEquityQuote;
  final double netPnlQuote;
  final double returnPercent;
  final double quantity;
  final double entryFillPrice;
  final double exitFillPrice;
  final double entryFeeQuote;
  final double exitFeeQuote;
}

class ReplayResearchMetrics {
  const ReplayResearchMetrics({
    required this.closedTradeCount,
    required this.openPositionCount,
    required this.winnerCount,
    required this.loserCount,
    required this.breakevenCount,
    required this.winRate,
    required this.grossProfitQuote,
    required this.grossLossQuote,
    required this.netWinningProfitQuote,
    required this.netLosingLossQuote,
    required this.profitFactor,
    required this.netProfitQuote,
    required this.netReturnPercent,
    required this.expectancyPerTradeQuote,
    required this.averageWinQuote,
    required this.averageLossQuote,
    required this.totalFeesQuote,
    required this.totalSlippageCostQuote,
    required this.endingEquityQuote,
    required this.equityCurveObservationCount,
    required this.maximumDrawdownQuote,
    required this.maximumDrawdownPercent,
    required this.winRateConfidenceInterval,
    required this.expectancyConfidenceInterval,
    required this.benchmark,
    required this.outperformancePercentagePoints,
  });

  final int closedTradeCount;
  final int openPositionCount;
  final int winnerCount;
  final int loserCount;
  final int breakevenCount;
  final double? winRate;
  /// Gross winners and losers before commissions and slippage.
  final double grossProfitQuote;
  final double grossLossQuote;

  /// Positive and negative net trade results after all recorded costs.
  final double netWinningProfitQuote;
  final double netLosingLossQuote;

  /// Profit factor based on net winners and net losers after costs.
  final double? profitFactor;
  final double netProfitQuote;
  final double netReturnPercent;
  final double? expectancyPerTradeQuote;
  final double? averageWinQuote;
  final double? averageLossQuote;
  final double totalFeesQuote;
  final double totalSlippageCostQuote;

  /// Uses the supplied mark-to-market curve when present; otherwise falls
  /// back to the closed-trade realized-equity curve.
  final double endingEquityQuote;
  final int equityCurveObservationCount;
  final double maximumDrawdownQuote;
  final double maximumDrawdownPercent;
  final ReplayConfidenceInterval? winRateConfidenceInterval;
  final ReplayConfidenceInterval? expectancyConfidenceInterval;
  final ReplayBenchmarkResult? benchmark;
  final double? outperformancePercentagePoints;

  /// Publication is a separate, independently reviewed gate. A report alone
  /// never enables live opportunity classifications.
  bool get publicationEligible => false;
}

class ReplayResearchEvaluator {
  const ReplayResearchEvaluator({
    this.exposureGuard = const ReplayPortfolioExposureGuard(),
  });

  final ReplayPortfolioExposureGuard exposureGuard;

  ReplayResearchMetrics evaluate({
    required Iterable<PointInTimeReplayTradeResult> trades,
    required double initialEquityQuote,
    ReplayBuyAndHoldBenchmark? benchmark,
    int bootstrapSamples = 2000,
    int randomSeed = 42,
    Iterable<ReplayEquityObservation> equityObservations = const [],
  }) {
    if (!initialEquityQuote.isFinite || initialEquityQuote <= 0) {
      throw ArgumentError.value(initialEquityQuote, 'initialEquityQuote');
    }
    if (bootstrapSamples < 100) {
      throw ArgumentError.value(
        bootstrapSamples,
        'bootstrapSamples',
        'At least 100 bootstrap samples are required.',
      );
    }

    final allTrades = trades.toList(growable: false);
    final positionWindows = <ReplayPortfolioPositionWindow>[];
    for (var index = 0; index < allTrades.length; index++) {
      final trade = allTrades[index];
      final entryAt = trade.entryBarOpenTimeUtc;
      if (entryAt == null) continue;
      positionWindows.add(
        ReplayPortfolioPositionWindow(
          positionId: 'replay-position-$index',
          entryAtUtc: entryAt,
          closedAtUtc: trade.closedAtUtc,
        ),
      );
    }
    exposureGuard.validateNonOverlapping(positionWindows);

    final openPositions = allTrades
        .where((trade) => trade.status == ReplayTradeStatus.open)
        .toList(growable: false);
    final closedTrades = allTrades
        .where((trade) => trade.isClosed)
        .toList(growable: false)
      ..sort((left, right) => left.closedAtUtc!.compareTo(right.closedAtUtc!));

    final netResults = closedTrades
        .map((trade) => trade.netRealizedPnlQuote)
        .toList(growable: false);
    for (final trade in allTrades) {
      if ((trade.isClosed &&
              (trade.closedAtUtc == null ||
                  trade.entryBarOpenTimeUtc == null)) ||
          (trade.status == ReplayTradeStatus.open &&
              (trade.closedAtUtc != null ||
                  trade.entryBarOpenTimeUtc == null))) {
        throw StateError('Replay trade outcome has inconsistent position times.');
      }
    }

    final winners = netResults.where((value) => value > 0).toList();
    final losers = netResults.where((value) => value < 0).toList();
    final breakeven = netResults.length - winners.length - losers.length;
    final grossResults = closedTrades
        .map((trade) => trade.grossRealizedPnlQuote)
        .toList(growable: false);
    final grossProfit = grossResults
        .where((value) => value > 0)
        .fold<double>(0, (total, value) => total + value);
    final grossLoss = grossResults
        .where((value) => value < 0)
        .fold<double>(0, (total, value) => total + value.abs());
    final netWinningProfit =
        winners.fold<double>(0, (total, value) => total + value);
    final netLosingLoss =
        losers.fold<double>(0, (total, value) => total + value.abs());
    final netProfit =
        netResults.fold<double>(0, (total, value) => total + value);
    final tradeCount = closedTrades.length;
    final expectancy = tradeCount == 0 ? null : netProfit / tradeCount;
    final averageWin = winners.isEmpty
        ? null
        : netWinningProfit / winners.length;
    final averageLoss = losers.isEmpty
        ? null
        : -netLosingLoss / losers.length;

    var totalFees = 0.0;
    var totalSlippage = 0.0;
    for (final trade in allTrades) {
      totalFees += trade.feesPaidQuote;
      totalSlippage += trade.totalSlippageCostQuote;
    }

    final observations = equityObservations.toList(growable: false);
    DateTime? previousObservationAt;
    for (final observation in observations) {
      if (!observation.atUtc.isUtc ||
          !observation.equityQuote.isFinite ||
          (previousObservationAt != null &&
              !observation.atUtc.isAfter(previousObservationAt))) {
        throw ArgumentError(
          'Equity observations must have finite values and strictly increasing UTC timestamps.',
        );
      }
      previousObservationAt = observation.atUtc;
    }

    var equity = initialEquityQuote;
    var peakEquity = initialEquityQuote;
    var maximumDrawdown = 0.0;
    var maximumDrawdownPercent = 0.0;

    void recordEquity(double value) {
      if (value > peakEquity) peakEquity = value;
      final drawdown = peakEquity - value;
      final drawdownPercent =
          peakEquity <= 0 ? 0.0 : drawdown / peakEquity * 100;
      if (drawdown > maximumDrawdown) maximumDrawdown = drawdown;
      if (drawdownPercent > maximumDrawdownPercent) {
        maximumDrawdownPercent = drawdownPercent;
      }
    }

    if (observations.isNotEmpty) {
      for (final observation in observations) {
        equity = observation.equityQuote;
        recordEquity(equity);
      }
    } else {
      for (final netResult in netResults) {
        equity += netResult;
        recordEquity(equity);
      }
    }

    final winRate = tradeCount == 0 ? null : winners.length / tradeCount;
    final winRateInterval = tradeCount == 0
        ? null
        : _wilsonInterval(winners.length, tradeCount);
    final expectancyInterval = netResults.length < 2
        ? null
        : _bootstrapMeanInterval(
            netResults,
            bootstrapSamples: bootstrapSamples,
            randomSeed: randomSeed,
          );
    final benchmarkResult = benchmark?.evaluate(initialEquityQuote);
    final strategyReturn =
        (equity - initialEquityQuote) / initialEquityQuote * 100;

    return ReplayResearchMetrics(
      closedTradeCount: tradeCount,
      openPositionCount: openPositions.length,
      winnerCount: winners.length,
      loserCount: losers.length,
      breakevenCount: breakeven,
      winRate: winRate,
      grossProfitQuote: grossProfit,
      grossLossQuote: grossLoss,
      netWinningProfitQuote: netWinningProfit,
      netLosingLossQuote: netLosingLoss,
      profitFactor: netLosingLoss == 0
          ? null
          : netWinningProfit / netLosingLoss,
      netProfitQuote: netProfit,
      netReturnPercent: strategyReturn,
      expectancyPerTradeQuote: expectancy,
      averageWinQuote: averageWin,
      averageLossQuote: averageLoss,
      totalFeesQuote: totalFees,
      totalSlippageCostQuote: totalSlippage,
      endingEquityQuote: equity,
      equityCurveObservationCount: observations.length,
      maximumDrawdownQuote: maximumDrawdown,
      maximumDrawdownPercent: maximumDrawdownPercent,
      winRateConfidenceInterval: winRateInterval,
      expectancyConfidenceInterval: expectancyInterval,
      benchmark: benchmarkResult,
      outperformancePercentagePoints: benchmarkResult == null
          ? null
          : strategyReturn - benchmarkResult.returnPercent,
    );
  }

  ReplayConfidenceInterval _wilsonInterval(int successes, int trials) {
    const z = 1.959963984540054;
    final proportion = successes / trials;
    final zSquared = z * z;
    final denominator = 1 + zSquared / trials;
    final centre =
        (proportion + zSquared / (2 * trials)) / denominator;
    final margin = z *
        sqrt(
          proportion * (1 - proportion) / trials +
              zSquared / (4 * trials * trials),
        ) /
        denominator;
    return ReplayConfidenceInterval(
      lower: (centre - margin).clamp(0, 1).toDouble(),
      upper: (centre + margin).clamp(0, 1).toDouble(),
      confidenceLevel: 0.95,
      sampleCount: trials,
    );
  }

  ReplayConfidenceInterval _bootstrapMeanInterval(
    List<double> samples, {
    required int bootstrapSamples,
    required int randomSeed,
  }) {
    final random = Random(randomSeed);
    final means = List<double>.generate(bootstrapSamples, (_) {
      var total = 0.0;
      for (var index = 0; index < samples.length; index++) {
        total += samples[random.nextInt(samples.length)];
      }
      return total / samples.length;
    })..sort();

    final lowerIndex = ((means.length - 1) * 0.025).floor();
    final upperIndex = ((means.length - 1) * 0.975).ceil();
    return ReplayConfidenceInterval(
      lower: means[lowerIndex],
      upper: means[upperIndex],
      confidenceLevel: 0.95,
      sampleCount: samples.length,
    );
  }
}
