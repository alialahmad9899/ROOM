import 'candle.dart';
import 'strategy_assessment.dart';

enum StrategyLifecycleStatus {
  monitoring,
  entryReached,
  targetReached,
  stopped,
  invalidated,
  expired,
  evaluated,
  dataStale,
  notCandidate,
  invalidInput,
}

/// Stateless evaluation of one completed market candle against a research
/// candidate. The caller supplies the previously persisted lifecycle state.
class StrategyLifecycleResult {
  StrategyLifecycleResult({
    required this.status,
    required this.reason,
    required this.evaluatedAt,
    required this.latestPrice,
    required this.latestCandleHigh,
    required this.latestCandleLow,
    required this.latestClosedCandleAt,
    Iterable<StrategyPriceTarget> reachedTargets = const [],
    this.entryReachedAt,
  }) : reachedTargets = List.unmodifiable(reachedTargets);

  final StrategyLifecycleStatus status;
  final String reason;
  final DateTime evaluatedAt;
  final double latestPrice;
  final double latestCandleHigh;
  final double latestCandleLow;
  final DateTime latestClosedCandleAt;
  final DateTime? entryReachedAt;

  /// Contains each newly crossed target, not merely the highest one.
  /// This lets the event store record TP1, TP2 and TP3 independently.
  final List<StrategyPriceTarget> reachedTargets;

  StrategyPriceTarget? get reachedTarget {
    if (reachedTargets.isEmpty) return null;
    return reachedTargets.reduce(
      (left, right) =>
          left.multipleR >= right.multipleR ? left : right,
    );
  }

  bool get isMonitoring => status == StrategyLifecycleStatus.monitoring;

  bool get isTerminal =>
      status == StrategyLifecycleStatus.stopped ||
      status == StrategyLifecycleStatus.invalidated ||
      status == StrategyLifecycleStatus.expired ||
      status == StrategyLifecycleStatus.evaluated;
}

class StrategyLifecycleEvaluator {
  const StrategyLifecycleEvaluator();

  /// Evaluates a confirmed, closed candle and derives OHLC/time directly
  /// from the market-data model so callers cannot accidentally pass an open bar.
  StrategyLifecycleResult evaluateClosedCandle({
    required StrategyAssessment assessment,
    required Candle candle,
    required String expectedInstrumentId,
    required String expectedSourceId,
    required DateTime candidateCreatedAt,
    required DateTime validUntil,
    required DateTime now,
    required StrategyLifecycleStatus previousStatus,
    required DateTime? entryReachedAt,
    required double? previouslyReachedTargetMultipleR,
    required Duration maximumDataAge,
  }) {
    if (!candle.isClosed) {
      throw ArgumentError('Lifecycle evaluation requires a confirmed closed candle.');
    }
    if (candle.interval != assessment.interval) {
      throw ArgumentError('Candle interval does not match the strategy execution interval.');
    }
    if (candle.instrumentId != expectedInstrumentId ||
        candle.sourceId != expectedSourceId) {
      throw ArgumentError('Candle market identity does not match the stored candidate.');
    }
    candle.validate();
    return evaluate(
      assessment: assessment,
      candidateCreatedAt: candidateCreatedAt,
      validUntil: validUntil,
      now: now,
      previousStatus: previousStatus,
      entryReachedAt: entryReachedAt,
      previouslyReachedTargetMultipleR: previouslyReachedTargetMultipleR,
      latestClosedCandleAt: candle.closeTimeUtc,
      maximumDataAge: maximumDataAge,
      latestPrice: candle.close,
      latestCandleHigh: candle.high,
      latestCandleLow: candle.low,
    );
  }

  StrategyLifecycleResult evaluate({
    required StrategyAssessment assessment,
    required DateTime candidateCreatedAt,
    required DateTime validUntil,
    required DateTime now,
    required StrategyLifecycleStatus previousStatus,
    required DateTime? entryReachedAt,
    required double? previouslyReachedTargetMultipleR,
    required DateTime latestClosedCandleAt,
    required Duration maximumDataAge,
    required double latestPrice,
    required double latestCandleHigh,
    required double latestCandleLow,
  }) {
    if (!assessment.isCandidate) {
      return _result(
        StrategyLifecycleStatus.notCandidate,
        assessment.reason,
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    final plan = assessment.pricePlan;
    if (plan == null ||
        maximumDataAge <= Duration.zero ||
        candidateCreatedAt.isAfter(now) ||
        !validUntil.isAfter(candidateCreatedAt) ||
        latestClosedCandleAt.isAfter(now) ||
        !_isPositiveFinite(latestPrice) ||
        !_isPositiveFinite(latestCandleHigh) ||
        !_isPositiveFinite(latestCandleLow) ||
        latestCandleHigh < latestCandleLow ||
        latestCandleHigh < latestPrice ||
        latestCandleLow > latestPrice ||
        (previouslyReachedTargetMultipleR != null &&
            (!_isPositiveFinite(previouslyReachedTargetMultipleR) ||
                !plan.targets.any(
                  (target) =>
                      target.multipleR == previouslyReachedTargetMultipleR,
                ))) ||
        !_isValidPlan(assessment.direction, plan)) {
      return _result(
        StrategyLifecycleStatus.invalidInput,
        'مدخلات دورة حياة الفرصة أو الشمعة المغلقة أو خطة السعر غير صالحة.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    if (previousStatus == StrategyLifecycleStatus.stopped ||
        previousStatus == StrategyLifecycleStatus.invalidated ||
        previousStatus == StrategyLifecycleStatus.expired ||
        previousStatus == StrategyLifecycleStatus.evaluated) {
      return _result(
        previousStatus,
        'هذه الفكرة وصلت إلى حالة نهائية ولا يعاد فتحها.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    // Expiry is time-based and decidable even when market data is stale.
    if (!now.isBefore(validUntil)) {
      return _result(
        StrategyLifecycleStatus.expired,
        'انتهت مدة صلاحية الفكرة قبل تحقق شرط إغلاقها.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    if (now.toUtc().difference(latestClosedCandleAt.toUtc()) >
        maximumDataAge) {
      return _result(
        StrategyLifecycleStatus.dataStale,
        'آخر شمعة مغلقة أقدم من الحد المسموح؛ لا يمكن تقييم الدخول أو الوقف أو الأهداف.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    final hasReachedEntry = entryReachedAt != null;
    final hasReachedTarget = previouslyReachedTargetMultipleR != null;
    final hasNewPostCandidateCandle =
        latestClosedCandleAt.toUtc().isAfter(candidateCreatedAt.toUtc());

    // The candle that created the candidate cannot also count as its entry.
    if (!hasNewPostCandidateCandle) {
      return _result(
        _ongoingStatus(
          previousStatus,
          hasReachedEntry: hasReachedEntry,
          hasReachedTarget: hasReachedTarget,
        ),
        'بانتظار شمعة مغلقة لاحقة لوقت إنشاء الفكرة حتى يبدأ تقييم الدخول.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    final entryTouched =
        latestCandleHigh >= plan.effectiveEntryZoneLowerBound &&
        latestCandleLow <= plan.effectiveEntryZoneUpperBound;
    final stopTouched = assessment.direction == StrategyDirection.long
        ? latestCandleLow <= plan.stopLoss
        : latestCandleHigh >= plan.stopLoss;

    // Conservative intrabar ordering: when the same candle reaches a stop
    // and an entry/target level, record the adverse stop outcome first.
    if (stopTouched) {
      final enteredBeforeOrDuringCandle = hasReachedEntry || entryTouched;
      return _result(
        enteredBeforeOrDuringCandle
            ? StrategyLifecycleStatus.stopped
            : StrategyLifecycleStatus.invalidated,
        enteredBeforeOrDuringCandle
            ? 'وصلت الفكرة إلى الدخول ثم لامست الشمعة وقف الخسارة؛ سُجلت النتيجة تحفظياً كوقف.'
            : 'تم إبطال الفكرة قبل الوصول إلى منطقة الدخول بسبب تجاوز الوقف.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt ??
            (entryTouched ? latestClosedCandleAt : null),
      );
    }

    // Do not count a target in the same candle that first touches entry.
    // The OHLC data cannot prove whether entry or target occurred first.
    if (hasReachedEntry) {
      final targetsTouched = plan.targets.where((target) {
        final isNewTarget = previouslyReachedTargetMultipleR == null ||
            target.multipleR > previouslyReachedTargetMultipleR;
        if (!isNewTarget) return false;
        return assessment.direction == StrategyDirection.long
            ? latestCandleHigh >= target.price
            : latestCandleLow <= target.price;
      }).toList(growable: false)
        ..sort((left, right) => left.multipleR.compareTo(right.multipleR));

      if (targetsTouched.isNotEmpty) {
        final highest = targetsTouched.last;
        return _result(
          StrategyLifecycleStatus.targetReached,
          'تم بلوغ ${targetsTouched.length} هدف جديد؛ أعلى هدف وصل إليه السعر ${highest.multipleR}R.',
          now,
          latestPrice,
          latestCandleHigh,
          latestCandleLow,
          latestClosedCandleAt,
          entryReachedAt: entryReachedAt,
          reachedTargets: targetsTouched,
        );
      }
    }

    if (hasReachedTarget ||
        previousStatus == StrategyLifecycleStatus.targetReached) {
      return _result(
        StrategyLifecycleStatus.targetReached,
        'تم بلوغ هدف سابق؛ الفكرة ما زالت قيد المتابعة للهدف التالي أو الإغلاق.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt,
      );
    }

    if (hasReachedEntry || entryTouched) {
      return _result(
        StrategyLifecycleStatus.entryReached,
        hasReachedEntry
            ? 'تم الوصول سابقاً إلى منطقة الدخول؛ الفكرة قيد المتابعة.'
            : 'لامست شمعة مغلقة منطقة الدخول لأول مرة.',
        now,
        latestPrice,
        latestCandleHigh,
        latestCandleLow,
        latestClosedCandleAt,
        entryReachedAt: entryReachedAt ?? latestClosedCandleAt,
      );
    }

    return _result(
      StrategyLifecycleStatus.monitoring,
      'الفكرة ما زالت قيد المراقبة؛ لم تُلمس منطقة الدخول ولم تُكسر شروطها.',
      now,
      latestPrice,
      latestCandleHigh,
      latestCandleLow,
      latestClosedCandleAt,
      entryReachedAt: entryReachedAt,
    );
  }

  StrategyLifecycleStatus _ongoingStatus(
    StrategyLifecycleStatus previousStatus, {
    required bool hasReachedEntry,
    required bool hasReachedTarget,
  }) {
    if (hasReachedTarget ||
        previousStatus == StrategyLifecycleStatus.targetReached) {
      return StrategyLifecycleStatus.targetReached;
    }
    if (hasReachedEntry ||
        previousStatus == StrategyLifecycleStatus.entryReached) {
      return StrategyLifecycleStatus.entryReached;
    }
    return StrategyLifecycleStatus.monitoring;
  }

  bool _isValidPlan(StrategyDirection direction, StrategyPricePlan plan) {
    if (direction == StrategyDirection.none ||
        !_isPositiveFinite(plan.referenceEntryPrice) ||
        !_isPositiveFinite(plan.effectiveEntryZoneLowerBound) ||
        !_isPositiveFinite(plan.effectiveEntryZoneUpperBound) ||
        plan.effectiveEntryZoneLowerBound >
            plan.effectiveEntryZoneUpperBound ||
        plan.referenceEntryPrice < plan.effectiveEntryZoneLowerBound ||
        plan.referenceEntryPrice > plan.effectiveEntryZoneUpperBound ||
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
    if ((direction == StrategyDirection.long &&
            stop >= plan.effectiveEntryZoneLowerBound) ||
        (direction == StrategyDirection.short &&
            stop <= plan.effectiveEntryZoneUpperBound)) {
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
    DateTime now,
    double latestPrice,
    double latestCandleHigh,
    double latestCandleLow,
    DateTime latestClosedCandleAt, {
    DateTime? entryReachedAt,
    Iterable<StrategyPriceTarget> reachedTargets = const [],
  }) {
    return StrategyLifecycleResult(
      status: status,
      reason: reason,
      evaluatedAt: now,
      latestPrice: latestPrice,
      latestCandleHigh: latestCandleHigh,
      latestCandleLow: latestCandleLow,
      latestClosedCandleAt: latestClosedCandleAt,
      entryReachedAt: entryReachedAt,
      reachedTargets: reachedTargets,
    );
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;
}
