import 'dart:math' as math;

import 'candle.dart';
import 'point_in_time_replay_entry_simulator.dart';
import 'point_in_time_replay_frame.dart';
import 'strategy_assessment.dart';
import 'strategy_risk_engine.dart';

enum ReplayTradeStatus {
  noCandidate,
  unsupportedDirection,
  waitingForEntry,
  entryMissed,
  entryExpired,
  rejectedByRisk,
  open,
  stopped,
  targetsCompleted,
}

enum ReplayTradeExitKind { stop, target }

class ReplayTradeExitFill {
  const ReplayTradeExitFill({
    required this.kind,
    required this.observedAtUtc,
    required this.candleOpenTimeUtc,
    required this.referenceExitPrice,
    required this.simulatedExitFillPrice,
    required this.quantity,
    required this.grossPnlQuote,
    required this.feeQuote,
    required this.slippageCostQuote,
    this.targetMultipleR,
  });

  final ReplayTradeExitKind kind;

  /// The bar close time is when this OHLC-based result became observable.
  final DateTime observedAtUtc;

  /// The candle in which the exit level was touched.
  final DateTime candleOpenTimeUtc;

  /// Stop/target level, or the worse opening price after a gap through stop.
  final double referenceExitPrice;
  final double simulatedExitFillPrice;
  final double quantity;
  final double grossPnlQuote;
  final double feeQuote;
  final double slippageCostQuote;
  final double? targetMultipleR;
}

/// Result for one research candidate. An OPEN result is deliberately not
/// forced closed at the end of the available sample.
class PointInTimeReplayTradeResult {
  PointInTimeReplayTradeResult({
    required this.status,
    required this.reason,
    required this.signalAvailableAtUtc,
    required this.replayEndedAtUtc,
    required this.entryBarOpenTimeUtc,
    required this.entryObservedAtUtc,
    required this.referenceEntryPrice,
    required this.simulatedEntryFillPrice,
    required this.initialQuantity,
    required this.remainingQuantity,
    required this.initialAccountEquityQuote,
    required this.entryFeeQuote,
    required this.grossRealizedPnlQuote,
    required this.exitFeesQuote,
    required this.allocatedEntryFeesOnClosedQuantityQuote,
    required this.unallocatedEntryFeesOnOpenQuantityQuote,
    required this.unrealizedGrossPnlQuote,
    required this.entrySlippageCostQuote,
    required this.exitSlippageCostQuote,
    required Iterable<ReplayTradeExitFill> exits,
    this.closedAtUtc,
    this.lastMarkPrice,
  }) : exits = List.unmodifiable(exits);

  final ReplayTradeStatus status;
  final String reason;
  final DateTime signalAvailableAtUtc;
  final DateTime replayEndedAtUtc;
  final DateTime? entryBarOpenTimeUtc;
  final DateTime? entryObservedAtUtc;
  final DateTime? closedAtUtc;
  final double? referenceEntryPrice;
  final double? simulatedEntryFillPrice;
  final double initialQuantity;
  final double remainingQuantity;
  final double initialAccountEquityQuote;
  final double entryFeeQuote;
  final double grossRealizedPnlQuote;
  final double exitFeesQuote;
  final double allocatedEntryFeesOnClosedQuantityQuote;
  final double unallocatedEntryFeesOnOpenQuantityQuote;
  final double unrealizedGrossPnlQuote;
  final double entrySlippageCostQuote;
  final double exitSlippageCostQuote;
  final double? lastMarkPrice;
  final List<ReplayTradeExitFill> exits;

  bool get hasPosition => initialQuantity > 0;
  bool get isClosed =>
      status == ReplayTradeStatus.stopped ||
      status == ReplayTradeStatus.targetsCompleted;

  /// Realized P&L after exit fees and the entry-fee share attributable to
  /// closed quantity. Open quantity and its entry-fee share remain unrealized.
  double get netRealizedPnlQuote =>
      grossRealizedPnlQuote -
      exitFeesQuote -
      allocatedEntryFeesOnClosedQuantityQuote;

  double get feesPaidQuote => entryFeeQuote + exitFeesQuote;

  double get totalSlippageCostQuote =>
      entrySlippageCostQuote + exitSlippageCostQuote;

  double get closedQuantity => initialQuantity - remainingQuantity;
}

/// Conservative, closed-bar trade simulation for a single point-in-time
/// strategy candidate.
///
/// Entry is based on the first eligible candle after an explicit delay. Exit
/// checks use only closed OHLC bars. When a bar touches both stop and one or
/// more targets, the stop is applied first to the entire remaining quantity.
/// Target allocations are explicit percentages of the original position;
/// they must sum to 100% and are rounded down to the supplied lot step, with
/// the final target receiving any residual quantity.
///
/// This is a candle-level research approximation. It does not model queue
/// priority, intrabar tick order, partial liquidity, spread, funding, taxes,
/// exchange filters, or actual orders.
class PointInTimeReplayTradeSimulator {
  PointInTimeReplayTradeSimulator({
    PointInTimeReplayEntrySimulator? entrySimulator,
    StrategyRiskEngine? riskEngine,
  })  : entrySimulator =
            entrySimulator ?? const PointInTimeReplayEntrySimulator(),
        riskEngine = riskEngine ?? const StrategyRiskEngine();

  final PointInTimeReplayEntrySimulator entrySimulator;
  final StrategyRiskEngine riskEngine;

  PointInTimeReplayTradeResult simulate({
    required PointInTimeReplayFrame frame,
    required StrategyAssessment assessment,
    required DateTime signalAvailableAtUtc,
    required Duration maximumEntryWait,
    required ReplayExecutionAssumptions execution,
    required double accountEquityQuote,
    required StrategyPositionRiskPolicy positionPolicy,
    required List<double> targetExitPercentages,
  }) {
    if (!frame.decisionTimeUtc.isUtc || !signalAvailableAtUtc.isUtc) {
      throw ArgumentError('Replay timestamps must be UTC.');
    }
    if (signalAvailableAtUtc.isAfter(frame.decisionTimeUtc)) {
      throw ArgumentError(
        'The signal cannot be available after the replay frame decision time.',
      );
    }
    if (maximumEntryWait <= Duration.zero) {
      throw ArgumentError.value(
        maximumEntryWait,
        'maximumEntryWait',
        'Must be positive.',
      );
    }
    if (!accountEquityQuote.isFinite || accountEquityQuote <= 0) {
      throw ArgumentError.value(accountEquityQuote, 'accountEquityQuote');
    }
    _validateTargetAllocations(assessment, targetExitPercentages);

    if (!assessment.isCandidate) {
      return _empty(
        frame: frame,
        signalAvailableAtUtc: signalAvailableAtUtc,
        accountEquityQuote: accountEquityQuote,
        status: ReplayTradeStatus.noCandidate,
        reason: 'لا توجد فرصة بحثية صالحة لمحاكاة الصفقة.',
      );
    }

    if (assessment.direction == StrategyDirection.short &&
        !execution.supportsShort) {
      return _empty(
        frame: frame,
        signalAvailableAtUtc: signalAvailableAtUtc,
        accountEquityQuote: accountEquityQuote,
        status: ReplayTradeStatus.unsupportedDirection,
        reason: 'البيع القصير غير مفعّل لهذا السوق في افتراضات المحاكاة.',
      );
    }

    final entry = entrySimulator.simulate(
      frame: frame,
      assessment: assessment,
      signalAvailableAtUtc: signalAvailableAtUtc,
      assumptions: execution,
    );
    if (!entry.isFilled) {
      final expiredAt = signalAvailableAtUtc.add(maximumEntryWait);
      final isExpired = !frame.decisionTimeUtc.isBefore(expiredAt) &&
          entry.status == ReplayEntryFillStatus.waitingForEligibleBar;
      final status = isExpired
          ? ReplayTradeStatus.entryExpired
          : switch (entry.status) {
              ReplayEntryFillStatus.notCandidate =>
                ReplayTradeStatus.noCandidate,
              ReplayEntryFillStatus.unsupportedDirection =>
                ReplayTradeStatus.unsupportedDirection,
              ReplayEntryFillStatus.waitingForEligibleBar =>
                ReplayTradeStatus.waitingForEntry,
              ReplayEntryFillStatus.entryZoneMissed =>
                ReplayTradeStatus.entryMissed,
              ReplayEntryFillStatus.filled => ReplayTradeStatus.waitingForEntry,
            };
      return _empty(
        frame: frame,
        signalAvailableAtUtc: signalAvailableAtUtc,
        accountEquityQuote: accountEquityQuote,
        status: status,
        reason: isExpired
            ? 'انتهت مهلة الدخول دون ظهور شمعة تنفيذ مؤهلة.'
            : entry.reason,
      );
    }

    final originalPlan = assessment.pricePlan!;
    final referenceOpen = entry.referenceOpenPrice!;
    final adjustedPlan = StrategyPricePlan(
      referenceEntryPrice: referenceOpen,
      stopLoss: originalPlan.stopLoss,
      riskDistance: (referenceOpen - originalPlan.stopLoss).abs(),
      riskDistanceAtr: originalPlan.riskDistanceAtr,
      targets: originalPlan.targets,
      entryZoneLowerBound: originalPlan.effectiveEntryZoneLowerBound,
      entryZoneUpperBound: originalPlan.effectiveEntryZoneUpperBound,
    );
    final costModel = StrategyTradingCostModel(
      feeBasisPointsPerSide: execution.feeBasisPointsPerSide,
      slippageBasisPointsPerSide: execution.slippageBasisPointsPerSide,
    );
    final sizing = riskEngine.calculate(
      direction: assessment.direction,
      plan: adjustedPlan,
      accountEquityQuote: accountEquityQuote,
      policy: positionPolicy,
      costs: costModel,
    );
    if (!sizing.isSized) {
      return _empty(
        frame: frame,
        signalAvailableAtUtc: signalAvailableAtUtc,
        accountEquityQuote: accountEquityQuote,
        status: ReplayTradeStatus.rejectedByRisk,
        reason: sizing.reason,
      );
    }

    final entryFill = sizing.estimatedEntryFillPrice!;
    final fillTolerance = math.max(entryFill, entry.simulatedFillPrice!) * 1e-10;
    if ((entryFill - entry.simulatedFillPrice!).abs() > fillTolerance) {
      throw StateError(
        'Entry simulator and risk engine disagree about the assumed fill.',
      );
    }

    final quantity = sizing.quantity!;
    var projectedRemainingQuantity = quantity;
    for (var index = 0; index < targetExitPercentages.length; index++) {
      final isLastTarget = index == targetExitPercentages.length - 1;
      final allocatedQuantity = isLastTarget
          ? projectedRemainingQuantity
          : _roundDownToStep(
              quantity * targetExitPercentages[index] / 100,
              positionPolicy.quantityStep,
            );
      final quantityTolerance = positionPolicy.quantityStep * 1e-9;
      if (!_isPositiveFinite(allocatedQuantity) ||
          allocatedQuantity + quantityTolerance <
              positionPolicy.minimumQuantity ||
          allocatedQuantity > projectedRemainingQuantity + quantityTolerance) {
        return _empty(
          frame: frame,
          signalAvailableAtUtc: signalAvailableAtUtc,
          accountEquityQuote: accountEquityQuote,
          status: ReplayTradeStatus.rejectedByRisk,
          reason:
              'توزيع الكمية الجزئية على الأهداف لا يحقق الحد الأدنى أو خطوة السوق.',
        );
      }
      projectedRemainingQuantity -= allocatedQuantity;
    }

    final entryFee = entryFill * quantity * costModel.feeRate;
    final entrySlippage =
        (entryFill - referenceOpen).abs() * quantity;
    var remaining = quantity;
    var grossRealized = 0.0;
    var exitFees = 0.0;
    var exitSlippage = 0.0;
    var closedAt = null as DateTime?;
    var terminalStatus = ReplayTradeStatus.open;
    final exits = <ReplayTradeExitFill>[];
    final bars = frame.candlesFor(assessment.interval);
    final entryOpenTimeMs =
        entry.executionCandleOpenTimeUtc!.millisecondsSinceEpoch;
    final isLong = assessment.direction == StrategyDirection.long;
    final stop = originalPlan.stopLoss;
    final targetIndexesReached = <int>{};

    for (final candle in bars) {
      if (candle.openTimeMs < entryOpenTimeMs) continue;
      if (!candle.isClosed ||
          candle.instrumentId != frame.instrumentId ||
          candle.sourceId != frame.sourceId) {
        throw StateError('Trade replay encountered an ineligible candle.');
      }
      candle.validate();

      final stopTouched =
          isLong ? candle.low <= stop : candle.high >= stop;
      if (stopTouched && remaining > 0) {
        // A gap through the stop receives the worse opening price.
        final rawStopPrice = isLong
            ? (candle.open < stop ? candle.open : stop)
            : (candle.open > stop ? candle.open : stop);
        final fillPrice = isLong
            ? rawStopPrice * (1 - costModel.slippageRate)
            : rawStopPrice * (1 + costModel.slippageRate);
        final fee = fillPrice * remaining * costModel.feeRate;
        final slippage = (fillPrice - rawStopPrice).abs() * remaining;
        final gross = isLong
            ? (fillPrice - entryFill) * remaining
            : (entryFill - fillPrice) * remaining;
        exits.add(
          ReplayTradeExitFill(
            kind: ReplayTradeExitKind.stop,
            observedAtUtc: candle.closeTimeUtc,
            candleOpenTimeUtc: candle.openTimeUtc,
            referenceExitPrice: rawStopPrice,
            simulatedExitFillPrice: fillPrice,
            quantity: remaining,
            grossPnlQuote: gross,
            feeQuote: fee,
            slippageCostQuote: slippage,
          ),
        );
        grossRealized += gross;
        exitFees += fee;
        exitSlippage += slippage;
        remaining = 0;
        closedAt = candle.closeTimeUtc;
        terminalStatus = ReplayTradeStatus.stopped;
        break;
      }

      for (var index = 0;
          index < originalPlan.targets.length && remaining > 0;
          index++) {
        if (targetIndexesReached.contains(index)) continue;
        final target = originalPlan.targets[index];
        final touched =
            isLong ? candle.high >= target.price : candle.low <= target.price;
        if (!touched) break;

        final isLastTarget = index == originalPlan.targets.length - 1;
        final allocated = isLastTarget
            ? remaining
            : _roundDownToStep(
                quantity * targetExitPercentages[index] / 100,
                positionPolicy.quantityStep,
              );
        if (!_isPositiveFinite(allocated) ||
            allocated + positionPolicy.quantityStep * 1e-9 <
                positionPolicy.minimumQuantity ||
            allocated > remaining + positionPolicy.quantityStep * 1e-9) {
          throw StateError(
            'Target allocation cannot satisfy the configured market lot limits.',
          );
        }
        final exitQuantity = allocated > remaining ? remaining : allocated;
        final rawTargetPrice = target.price;
        final fillPrice = isLong
            ? rawTargetPrice * (1 - costModel.slippageRate)
            : rawTargetPrice * (1 + costModel.slippageRate);
        final fee = fillPrice * exitQuantity * costModel.feeRate;
        final slippage =
            (fillPrice - rawTargetPrice).abs() * exitQuantity;
        final gross = isLong
            ? (fillPrice - entryFill) * exitQuantity
            : (entryFill - fillPrice) * exitQuantity;

        exits.add(
          ReplayTradeExitFill(
            kind: ReplayTradeExitKind.target,
            observedAtUtc: candle.closeTimeUtc,
            candleOpenTimeUtc: candle.openTimeUtc,
            referenceExitPrice: rawTargetPrice,
            simulatedExitFillPrice: fillPrice,
            quantity: exitQuantity,
            grossPnlQuote: gross,
            feeQuote: fee,
            slippageCostQuote: slippage,
            targetMultipleR: target.multipleR,
          ),
        );
        grossRealized += gross;
        exitFees += fee;
        exitSlippage += slippage;
        remaining -= exitQuantity;
        if (remaining < positionPolicy.quantityStep * 1e-9) {
          remaining = 0;
        }
        targetIndexesReached.add(index);
        if (remaining == 0) {
          closedAt = candle.closeTimeUtc;
          terminalStatus = ReplayTradeStatus.targetsCompleted;
          break;
        }
      }
      if (remaining == 0) break;
    }

    final closedQuantity = quantity - remaining;
    final allocatedEntryFee = entryFee * (closedQuantity / quantity);
    final unallocatedEntryFee = entryFee - allocatedEntryFee;
    final lastMark = bars
        .where((bar) => bar.openTimeMs >= entryOpenTimeMs)
        .fold<Candle?>(null, (previous, current) => current)
        ?.close;
    final unrealizedGross = remaining == 0 || lastMark == null
        ? 0.0
        : (isLong
                ? lastMark - entryFill
                : entryFill - lastMark) *
            remaining;

    return PointInTimeReplayTradeResult(
      status: terminalStatus,
      reason: terminalStatus == ReplayTradeStatus.stopped
          ? 'تم إغلاق الكمية المتبقية عند الوقف وفق ترتيب تحفظي للشمعة.'
          : terminalStatus == ReplayTradeStatus.targetsCompleted
              ? 'اكتملت جميع الأهداف وأُغلقت الكمية المتبقية.'
              : 'بقي جزء من المركز مفتوحاً عند نهاية العينة؛ لم نفرض إغلاقاً اصطناعياً.',
      signalAvailableAtUtc: signalAvailableAtUtc,
      replayEndedAtUtc: frame.decisionTimeUtc,
      entryBarOpenTimeUtc: entry.executionCandleOpenTimeUtc,
      entryObservedAtUtc: bars
          .firstWhere((bar) => bar.openTimeMs == entryOpenTimeMs)
          .closeTimeUtc,
      closedAtUtc: closedAt,
      referenceEntryPrice: referenceOpen,
      simulatedEntryFillPrice: entryFill,
      initialQuantity: quantity,
      remainingQuantity: remaining,
      initialAccountEquityQuote: accountEquityQuote,
      entryFeeQuote: entryFee,
      grossRealizedPnlQuote: grossRealized,
      exitFeesQuote: exitFees,
      allocatedEntryFeesOnClosedQuantityQuote: allocatedEntryFee,
      unallocatedEntryFeesOnOpenQuantityQuote: unallocatedEntryFee,
      unrealizedGrossPnlQuote: unrealizedGross,
      entrySlippageCostQuote: entrySlippage,
      exitSlippageCostQuote: exitSlippage,
      exits: exits,
      lastMarkPrice: lastMark,
    );
  }

  PointInTimeReplayTradeResult _empty({
    required PointInTimeReplayFrame frame,
    required DateTime signalAvailableAtUtc,
    required double accountEquityQuote,
    required ReplayTradeStatus status,
    required String reason,
  }) {
    return PointInTimeReplayTradeResult(
      status: status,
      reason: reason,
      signalAvailableAtUtc: signalAvailableAtUtc,
      replayEndedAtUtc: frame.decisionTimeUtc,
      entryBarOpenTimeUtc: null,
      entryObservedAtUtc: null,
      referenceEntryPrice: null,
      simulatedEntryFillPrice: null,
      initialQuantity: 0,
      remainingQuantity: 0,
      initialAccountEquityQuote: accountEquityQuote,
      entryFeeQuote: 0,
      grossRealizedPnlQuote: 0,
      exitFeesQuote: 0,
      allocatedEntryFeesOnClosedQuantityQuote: 0,
      unallocatedEntryFeesOnOpenQuantityQuote: 0,
      unrealizedGrossPnlQuote: 0,
      entrySlippageCostQuote: 0,
      exitSlippageCostQuote: 0,
      exits: const [],
    );
  }

  void _validateTargetAllocations(
    StrategyAssessment assessment,
    List<double> percentages,
  ) {
    final plan = assessment.pricePlan;
    if (!assessment.isCandidate) return;
    if (plan == null || percentages.length != plan.targets.length) {
      throw ArgumentError(
        'Each target must have an explicit exit allocation percentage.',
      );
    }
    if (percentages.any(
      (value) => !value.isFinite || value <= 0 || value > 100,
    )) {
      throw ArgumentError('Target exit percentages must be in (0, 100].');
    }
    final total = percentages.fold<double>(0, (sum, value) => sum + value);
    if ((total - 100).abs() > 1e-8) {
      throw ArgumentError(
        'Target exit percentages must sum to exactly 100%.',
      );
    }
  }

  double _roundDownToStep(double value, double step) {
    final units = (value / step + 1e-9).floor();
    return units * step;
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;
}

class ReplayPortfolioPositionWindow {
  const ReplayPortfolioPositionWindow({
    required this.positionId,
    required this.entryAtUtc,
    required this.closedAtUtc,
  });

  final String positionId;
  final DateTime entryAtUtc;

  /// Null means the position was still open at the end of the replay sample.
  final DateTime? closedAtUtc;
}

class ReplayPortfolioOverlapViolation {
  const ReplayPortfolioOverlapViolation({
    required this.firstPositionId,
    required this.secondPositionId,
    required this.firstClosedAtUtc,
    required this.secondEntryAtUtc,
  });

  final String firstPositionId;
  final String secondPositionId;
  final DateTime? firstClosedAtUtc;
  final DateTime secondEntryAtUtc;
}

/// Offline audit for a one-position portfolio. A new position may start only
/// after the previous position's exit was observable; an open position blocks
/// all later entries, including opposite-direction positions.
class ReplayPortfolioExposureGuard {
  const ReplayPortfolioExposureGuard();

  List<ReplayPortfolioOverlapViolation> findViolations(
    Iterable<ReplayPortfolioPositionWindow> positions,
  ) {
    final sorted = positions.toList()
      ..sort((left, right) => left.entryAtUtc.compareTo(right.entryAtUtc));
    final violations = <ReplayPortfolioOverlapViolation>[];
    final seenIds = <String>{};
    ReplayPortfolioPositionWindow? blockingPosition;
    for (final current in sorted) {
      if (current.positionId.trim().isEmpty ||
          !seenIds.add(current.positionId) ||
          !current.entryAtUtc.isUtc ||
          (current.closedAtUtc != null &&
              (!current.closedAtUtc!.isUtc ||
                  !current.closedAtUtc!.isAfter(current.entryAtUtc)))) {
        throw ArgumentError('Portfolio position identity or timestamps are invalid.');
      }

      final blocker = blockingPosition;
      if (blocker != null) {
        final blockerClose = blocker.closedAtUtc;
        if (blockerClose == null ||
            current.entryAtUtc.isBefore(blockerClose)) {
          violations.add(
            ReplayPortfolioOverlapViolation(
              firstPositionId: blocker.positionId,
              secondPositionId: current.positionId,
              firstClosedAtUtc: blockerClose,
              secondEntryAtUtc: current.entryAtUtc,
            ),
          );
        }
      }

      final currentClose = current.closedAtUtc;
      final existingClose = blockingPosition?.closedAtUtc;
      final shouldReplaceBlocker = blockingPosition == null ||
          (existingClose != null &&
              (currentClose == null || currentClose.isAfter(existingClose)));
      if (shouldReplaceBlocker) {
        blockingPosition = current;
      }
    }
    return List.unmodifiable(violations);
  }

  void validateNonOverlapping(
    Iterable<ReplayPortfolioPositionWindow> positions,
  ) {
    final violations = findViolations(positions);
    if (violations.isNotEmpty) {
      throw StateError(
        'Replay portfolio contains overlapping or conflicting positions.',
      );
    }
  }
}
