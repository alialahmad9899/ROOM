import 'candle.dart';
import 'point_in_time_replay_frame.dart';
import 'strategy_assessment.dart';

enum ReplayEntryFillStatus {
  notCandidate,
  unsupportedDirection,
  waitingForEligibleBar,
  entryZoneMissed,
  filled,
}

/// Explicit assumptions for a hypothetical market-style entry.
///
/// These values are research inputs, not exchange facts. The caller must
/// provide fees, slippage, delay and whether short exposure is supported.
class ReplayExecutionAssumptions {
  ReplayExecutionAssumptions({
    required this.executionDelay,
    required this.feeBasisPointsPerSide,
    required this.slippageBasisPointsPerSide,
    required this.supportsShort,
  }) {
    if (executionDelay.isNegative) {
      throw ArgumentError.value(
        executionDelay,
        'executionDelay',
        'Cannot be negative.',
      );
    }
    if (!feeBasisPointsPerSide.isFinite ||
        feeBasisPointsPerSide < 0 ||
        feeBasisPointsPerSide >= 10000) {
      throw ArgumentError.value(
        feeBasisPointsPerSide,
        'feeBasisPointsPerSide',
      );
    }
    if (!slippageBasisPointsPerSide.isFinite ||
        slippageBasisPointsPerSide < 0 ||
        slippageBasisPointsPerSide >= 10000) {
      throw ArgumentError.value(
        slippageBasisPointsPerSide,
        'slippageBasisPointsPerSide',
      );
    }
  }

  final Duration executionDelay;
  final double feeBasisPointsPerSide;
  final double slippageBasisPointsPerSide;

  /// Must remain false for the currently enabled BTCUSDT Spot instrument.
  final bool supportsShort;

  double get feeRatePerSide => feeBasisPointsPerSide / 10000;
  double get slippageRatePerSide => slippageBasisPointsPerSide / 10000;
}

class ReplayEntryFillResult {
  const ReplayEntryFillResult({
    required this.status,
    required this.reason,
    required this.signalAvailableAtUtc,
    required this.earliestEligibleBarOpenAtUtc,
    this.executionCandleOpenTimeUtc,
    this.referenceOpenPrice,
    this.simulatedFillPrice,
    this.estimatedEntryFeePerUnitQuote,
    this.slippageCostPerUnitQuote,
  });

  final ReplayEntryFillStatus status;
  final String reason;
  final DateTime signalAvailableAtUtc;
  final DateTime earliestEligibleBarOpenAtUtc;
  final DateTime? executionCandleOpenTimeUtc;
  final double? referenceOpenPrice;
  final double? simulatedFillPrice;

  /// One-side estimated entry fee for one unit of the base asset.
  ///
  /// This is denominated in the quote asset, e.g. USDT per BTC, and is not
  /// multiplied by a position quantity.
  final double? estimatedEntryFeePerUnitQuote;

  /// Absolute difference between the bar-open proxy and simulated fill price.
  final double? slippageCostPerUnitQuote;

  bool get isFilled => status == ReplayEntryFillStatus.filled;
}

/// Conservative, bar-based entry simulation for point-in-time research.
///
/// The simulator waits until a closed candle is present in the supplied
/// point-in-time frame, then uses the first candle whose OPEN timestamp is
/// at or after the signal plus the configured delay. A zero delay still
/// requires a candle that opens strictly after the signal timestamp.
///
/// The candle open is a coarse historical proxy, not a tick-level fill.
/// Adverse slippage is applied once to that proxy and one-side fees are
/// reported per base-asset unit. If the first eligible open or its slippage-
/// adjusted fill falls outside the candidate's entry zone, the candidate is
/// skipped rather than chased at a later price.
///
/// This class does not simulate exits, partial fills, quantity, portfolio
/// overlap, borrow/funding, market lot filters or realized P&L.
class PointInTimeReplayEntrySimulator {
  const PointInTimeReplayEntrySimulator();

  ReplayEntryFillResult simulate({
    required PointInTimeReplayFrame frame,
    required StrategyAssessment assessment,
    required DateTime signalAvailableAtUtc,
    required ReplayExecutionAssumptions assumptions,
  }) {
    if (!frame.decisionTimeUtc.isUtc || !signalAvailableAtUtc.isUtc) {
      throw ArgumentError('Replay timestamps must be UTC.');
    }
    if (signalAvailableAtUtc.isAfter(frame.decisionTimeUtc)) {
      throw ArgumentError(
        'The signal cannot be available after the replay frame decision time.',
      );
    }

    if (!assessment.isCandidate) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.notCandidate,
        reason: 'لا يوجد مرشح بحثي بخطة دخول قابلة للمحاكاة.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc:
            _earliestEligibleOpen(signalAvailableAtUtc, assumptions),
      );
    }

    if (assessment.direction == StrategyDirection.short &&
        !assumptions.supportsShort) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.unsupportedDirection,
        reason: 'نموذج التنفيذ الحالي لا يسمح بفتح مركز قصير لهذا السوق.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc:
            _earliestEligibleOpen(signalAvailableAtUtc, assumptions),
      );
    }

    if (assessment.direction != StrategyDirection.long &&
        assessment.direction != StrategyDirection.short) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.notCandidate,
        reason: 'اتجاه المرشح غير صالح لمحاكاة الدخول.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc:
            _earliestEligibleOpen(signalAvailableAtUtc, assumptions),
      );
    }

    final plan = assessment.pricePlan!;
    final lower = plan.effectiveEntryZoneLowerBound;
    final upper = plan.effectiveEntryZoneUpperBound;
    if (!_isPositiveFinite(plan.referenceEntryPrice) ||
        !_isPositiveFinite(lower) ||
        !_isPositiveFinite(upper) ||
        lower > upper ||
        plan.referenceEntryPrice < lower ||
        plan.referenceEntryPrice > upper) {
      throw ArgumentError('The candidate entry zone is invalid.');
    }

    final earliestOpen = _earliestEligibleOpen(
      signalAvailableAtUtc,
      assumptions,
    );
    final earliestOpenMs = earliestOpen.millisecondsSinceEpoch;
    Candle? executionCandle;
    for (final candle in frame.candlesFor(assessment.interval)) {
      if (candle.openTimeMs >= earliestOpenMs) {
        executionCandle = candle;
        break;
      }
    }

    if (executionCandle == null) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.waitingForEligibleBar,
        reason: 'لم تصبح شمعة مؤهلة متاحة بعد تأخير التنفيذ المحدد؛ تستمر المحاكاة بالانتظار.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc: earliestOpen,
      );
    }

    executionCandle.validate();
    final openPrice = executionCandle.open;
    if (openPrice < lower || openPrice > upper) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.entryZoneMissed,
        reason: 'افتتاح أول شمعة مؤهلة خارج منطقة الدخول؛ تم تخطي المرشح دون مطاردة السعر.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc: earliestOpen,
        executionCandleOpenTimeUtc: executionCandle.openTimeUtc,
        referenceOpenPrice: openPrice,
      );
    }

    final slippage = assumptions.slippageRatePerSide;
    final isLong = assessment.direction == StrategyDirection.long;
    final fillPrice =
        isLong ? openPrice * (1 + slippage) : openPrice * (1 - slippage);
    if (!_isPositiveFinite(fillPrice) || fillPrice < lower || fillPrice > upper) {
      return ReplayEntryFillResult(
        status: ReplayEntryFillStatus.entryZoneMissed,
        reason: 'أخرج الانزلاق السعري المفترض سعر الدخول خارج المنطقة المعتمدة؛ لم تُسجل تعبئة.',
        signalAvailableAtUtc: signalAvailableAtUtc,
        earliestEligibleBarOpenAtUtc: earliestOpen,
        executionCandleOpenTimeUtc: executionCandle.openTimeUtc,
        referenceOpenPrice: openPrice,
      );
    }

    final entryFee = fillPrice * assumptions.feeRatePerSide;
    final slippageCost = (fillPrice - openPrice).abs();
    if (!entryFee.isFinite || !slippageCost.isFinite) {
      throw StateError('The simulated entry costs are not finite.');
    }

    return ReplayEntryFillResult(
      status: ReplayEntryFillStatus.filled,
      reason: 'تعبئة بحثية عند افتتاح أول شمعة مؤهلة، بعد تطبيق الانزلاق والرسوم المدخلة.',
      signalAvailableAtUtc: signalAvailableAtUtc,
      earliestEligibleBarOpenAtUtc: earliestOpen,
      executionCandleOpenTimeUtc: executionCandle.openTimeUtc,
      referenceOpenPrice: openPrice,
      simulatedFillPrice: fillPrice,
      estimatedEntryFeePerUnitQuote: entryFee,
      slippageCostPerUnitQuote: slippageCost,
    );
  }

  DateTime _earliestEligibleOpen(
    DateTime signalAvailableAtUtc,
    ReplayExecutionAssumptions assumptions,
  ) {
    final delayMs =
        (assumptions.executionDelay.inMicroseconds + 999) ~/ 1000;
    final strictAfterSignalMs =
        signalAvailableAtUtc.millisecondsSinceEpoch + 1;
    final delayedOpenMs =
        signalAvailableAtUtc.millisecondsSinceEpoch + delayMs;
    final earliestMs = delayedOpenMs > strictAfterSignalMs
        ? delayedOpenMs
        : strictAfterSignalMs;
    return DateTime.fromMillisecondsSinceEpoch(earliestMs, isUtc: true);
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;
}
