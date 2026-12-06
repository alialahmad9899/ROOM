import 'strategy_assessment.dart';

enum StrategyLifecycleStatus {
  monitoring,
  targetReached,
  invalidated,
  expired,
  dataStale,
  notCandidate,
  invalidInput,
}

/// Stateless evaluation of a research candidate's current lifecycle.
///
/// Callers must preserve [candidateCreatedAt] and [validUntil] for the
/// candidate's stable identity (instrument + strategy + interval). Do not
/// reset these timestamps every time market analysis is recalculated.
class StrategyLifecycleResult {
  const StrategyLifecycleResult({
    required this.status,
    required this.reason,
    required this.evaluatedAt,
    this.latestPrice,
    this.latestClosedCandleAt,
    this.reachedTarget,
  });

  final StrategyLifecycleStatus status;
  final String reason;
  final DateTime evaluatedAt;
  final double? latestPrice;
  final DateTime? latestClosedCandleAt;
  final StrategyPriceTarget? reachedTarget;

  bool get isMonitoring => status == StrategyLifecycleStatus.monitoring;

  /// A stale data result is temporary and can be evaluated again after a
  /// fresh closed candle arrives. Other non-monitoring states are terminal
  /// for this candidate evaluation.
  bool get isTerminal =>
      status == StrategyLifecycleStatus.targetReached ||
      status == StrategyLifecycleStatus.invalidated ||
      status == StrategyLifecycleStatus.expired ||
      status == StrategyLifecycleStatus.notCandidate ||
      status == StrategyLifecycleStatus.invalidInput;
}

class StrategyLifecycleEvaluator {
  const StrategyLifecycleEvaluator();

  StrategyLifecycleResult evaluate({
    required StrategyAssessment assessment,
    required DateTime candidateCreatedAt,
    required DateTime validUntil,
    required DateTime now,
    required DateTime latestClosedCandleAt,
    required Duration maximumDataAge,
    required double latestPrice,
  }) {
    if (!assessment.isCandidate) {
      return _result(
        StrategyLifecycleStatus.notCandidate,
        assessment.reason,
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      );
    }

    final plan = assessment.pricePlan;
    if (plan == null ||
        maximumDataAge <= Duration.zero ||
        candidateCreatedAt.isAfter(now) ||
        !validUntil.isAfter(candidateCreatedAt) ||
        latestClosedCandleAt.isAfter(now) ||
        !latestPrice.isFinite ||
        latestPrice <= 0 ||
        !_isValidPlan(assessment.direction, plan)) {
      return _result(
        StrategyLifecycleStatus.invalidInput,
        'مدخلات دورة حياة الفرصة أو خطة السعر غير صالحة.',
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      );
    }

    // Expiry is time-based and remains decidable even when market data is
    // stale. The deadline is exclusive: the candidate expires at validUntil.
    if (!now.isBefore(validUntil)) {
      return _result(
        StrategyLifecycleStatus.expired,
        'انتهت صلاحية المرشح البحثي.',
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      );
    }

    final dataAge = now.difference(latestClosedCandleAt);
    if (dataAge > maximumDataAge) {
      return _result(
        StrategyLifecycleStatus.dataStale,
        'آخر شمعة مغلقة أقدم من الحد المسموح؛ لا يمكن تقييم المرشح بأمان.',
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      );
    }

    final stopWasBreached = assessment.direction == StrategyDirection.long
        ? latestPrice <= plan.stopLoss
        : latestPrice >= plan.stopLoss;
    if (stopWasBreached) {
      return _result(
        StrategyLifecycleStatus.invalidated,
        'تم تجاوز مستوى وقف الخسارة؛ أُبطل المرشح البحثي.',
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      );
    }

    final reachedTargets = plan.targets.where((target) {
      return assessment.direction == StrategyDirection.long
          ? latestPrice >= target.price
          : latestPrice <= target.price;
    }).toList(growable: false);

    if (reachedTargets.isNotEmpty) {
      final highestReached = reachedTargets.reduce(
        (left, right) =>
            left.multipleR >= right.multipleR ? left : right,
      );
      return _result(
        StrategyLifecycleStatus.targetReached,
        'وصل السعر إلى هدف ${highestReached.multipleR}R أو تجاوزه.',
        now,
        latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
        reachedTarget: highestReached,
      );
    }

    return _result(
      StrategyLifecycleStatus.monitoring,
      'المرشح ما زال ضمن الصلاحية ولم يتحقق شرط الإبطال أو أي هدف.',
      now,
      latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
    );
  }

  bool _isValidPlan(StrategyDirection direction, StrategyPricePlan plan) {
    if (direction == StrategyDirection.none ||
        !_isPositiveFinite(plan.referenceEntryPrice) ||
        !_isPositiveFinite(plan.stopLoss) ||
        !_isPositiveFinite(plan.riskDistance) ||
        !_isPositiveFinite(plan.riskDistanceAtr) ||
        plan.targets.isEmpty) {
      return false;
    }

    final entry = plan.referenceEntryPrice;
    final stop = plan.stopLoss;
    final expectedRiskDistance = (entry - stop).abs();
    final tolerance = (entry > stop ? entry : stop) * 1e-8;
    if ((expectedRiskDistance - plan.riskDistance).abs() > tolerance) {
      return false;
    }
    if ((direction == StrategyDirection.long && stop >= entry) ||
        (direction == StrategyDirection.short && stop <= entry)) {
      return false;
    }

    var previousMultipleR = 0.0;
    var previousTargetPrice = entry;
    for (final target in plan.targets) {
      if (!_isPositiveFinite(target.multipleR) ||
          !_isPositiveFinite(target.price) ||
          target.multipleR <= previousMultipleR) {
        return false;
      }
      final movesInProfitDirection = direction == StrategyDirection.long
          ? target.price > previousTargetPrice
          : target.price < previousTargetPrice;
      if (!movesInProfitDirection) return false;
      previousMultipleR = target.multipleR;
      previousTargetPrice = target.price;
    }
    return true;
  }

  StrategyLifecycleResult _result(
    StrategyLifecycleStatus status,
    String reason,
    DateTime now, {
    double? latestPrice,
    DateTime? latestClosedCandleAt,
    StrategyPriceTarget? reachedTarget,
  }) {
    return StrategyLifecycleResult(
      status: status,
      reason: reason,
      evaluatedAt: now,
      latestPrice: latestPrice,
        latestClosedCandleAt: latestClosedCandleAt,
      reachedTarget: reachedTarget,
    );
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;
}
