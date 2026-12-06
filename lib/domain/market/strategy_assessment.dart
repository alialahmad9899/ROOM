import 'market_interval.dart';

enum BaselineStrategyKind { trendFollowing, meanReversion }

enum StrategyDirection { long, short, none }

enum StrategyAssessmentStatus { monitoring, waiting }

class StrategyPriceTarget {
  const StrategyPriceTarget({
    required this.multipleR,
    required this.price,
  });

  /// Target distance expressed as a multiple of the initial price risk (R).
  final double multipleR;
  final double price;
}

class StrategyPricePlan {
  const StrategyPricePlan({
    required this.referenceEntryPrice,
    required this.stopLoss,
    required this.riskDistance,
    required this.riskDistanceAtr,
    required this.targets,
    this.entryZoneLowerBound,
    this.entryZoneUpperBound,
  });

  /// The latest closed-candle price used for research, not a promised fill.
  final double referenceEntryPrice;
  final double stopLoss;
  final double riskDistance;
  final double riskDistanceAtr;
  final List<StrategyPriceTarget> targets;
  final double? entryZoneLowerBound;
  final double? entryZoneUpperBound;

  double get effectiveEntryZoneLowerBound =>
      entryZoneLowerBound ?? referenceEntryPrice;
  double get effectiveEntryZoneUpperBound =>
      entryZoneUpperBound ?? referenceEntryPrice;
}

class StrategyAssessment {
  StrategyAssessment({
    required this.strategy,
    required this.interval,
    required this.direction,
    required this.status,
    required this.reason,
    required Iterable<String> evidence,
    this.pricePlan,
  }) : evidence = List.unmodifiable(evidence);

  final BaselineStrategyKind strategy;
  final MarketInterval interval;
  final StrategyDirection direction;
  final StrategyAssessmentStatus status;
  final String reason;
  final List<String> evidence;
  final StrategyPricePlan? pricePlan;

  bool get isCandidate =>
      direction != StrategyDirection.none && pricePlan != null;

  /// Publication remains disabled until backtesting, costs and calibration
  /// gates are implemented and independently passed.
  bool get isPublishable => false;

  factory StrategyAssessment.waiting({
    required BaselineStrategyKind strategy,
    required MarketInterval interval,
    required String reason,
  }) {
    return StrategyAssessment(
      strategy: strategy,
      interval: interval,
      direction: StrategyDirection.none,
      status: StrategyAssessmentStatus.waiting,
      reason: reason,
      evidence: const [],
    );
  }
}
