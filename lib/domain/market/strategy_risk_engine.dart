import 'dart:math' as math;

import 'strategy_assessment.dart';

enum StrategyRiskSizingState { sized, rejected }

/// Explicit per-side cost assumptions for a hypothetical round trip.
/// These are inputs, not live exchange fee data.
class StrategyTradingCostModel {
  StrategyTradingCostModel({
    required this.feeBasisPointsPerSide,
    required this.slippageBasisPointsPerSide,
  }) {
    if (!feeBasisPointsPerSide.isFinite ||
        feeBasisPointsPerSide < 0 ||
        feeBasisPointsPerSide >= 10000) {
      throw ArgumentError.value(feeBasisPointsPerSide, 'feeBasisPointsPerSide');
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

  final double feeBasisPointsPerSide;
  final double slippageBasisPointsPerSide;

  double get feeRate => feeBasisPointsPerSide / 10000;
  double get slippageRate => slippageBasisPointsPerSide / 10000;
}

/// Conservative unleveraged limits. Percentages use account equity in the
/// instrument's quote currency; exposure cannot exceed 100% of equity.
class StrategyPositionRiskPolicy {
  StrategyPositionRiskPolicy({
    required this.riskPercentOfEquity,
    required this.maximumExposurePercentOfEquity,
    required this.minimumQuantity,
    required this.quantityStep,
  }) {
    if (!riskPercentOfEquity.isFinite ||
        riskPercentOfEquity <= 0 ||
        riskPercentOfEquity > 5) {
      throw ArgumentError.value(
        riskPercentOfEquity,
        'riskPercentOfEquity',
        'Must be greater than 0 and no more than 5%.',
      );
    }
    if (!maximumExposurePercentOfEquity.isFinite ||
        maximumExposurePercentOfEquity <= 0 ||
        maximumExposurePercentOfEquity > 100) {
      throw ArgumentError.value(
        maximumExposurePercentOfEquity,
        'maximumExposurePercentOfEquity',
        'Must be greater than 0 and no more than 100%.',
      );
    }
    if (!minimumQuantity.isFinite || minimumQuantity <= 0) {
      throw ArgumentError.value(minimumQuantity, 'minimumQuantity');
    }
    if (!quantityStep.isFinite || quantityStep <= 0) {
      throw ArgumentError.value(quantityStep, 'quantityStep');
    }
  }

  final double riskPercentOfEquity;
  final double maximumExposurePercentOfEquity;
  final double minimumQuantity;
  final double quantityStep;
}

class StrategyTargetNetEstimate {
  const StrategyTargetNetEstimate({
    required this.target,
    required this.estimatedExitFillPrice,
    required this.grossProfitQuote,
    required this.estimatedFeesQuote,
    required this.estimatedNetProfitQuote,
    required this.netMultipleR,
  });

  final StrategyPriceTarget target;
  final double estimatedExitFillPrice;
  final double grossProfitQuote;
  final double estimatedFeesQuote;
  final double estimatedNetProfitQuote;

  /// Net scenario return divided by estimated stop loss after costs.
  /// This is not a probability of success.
  final double netMultipleR;
}

class StrategyRiskSizingResult {
  const StrategyRiskSizingResult({
    required this.state,
    required this.reason,
    this.accountEquityQuote,
    this.riskBudgetQuote,
    this.maximumExposureQuote,
    this.estimatedEntryFillPrice,
    this.estimatedStopFillPrice,
    this.quantity,
    this.positionNotionalQuote,
    this.grossStopLossQuote,
    this.slippageImpactQuote,
    this.estimatedFeesAtStopQuote,
    this.maximumLossAfterCostsQuote,
    this.targets = const [],
  });

  const StrategyRiskSizingResult.rejected(String reason)
      : this(
          state: StrategyRiskSizingState.rejected,
          reason: reason,
        );

  final StrategyRiskSizingState state;
  final String reason;
  final double? accountEquityQuote;
  final double? riskBudgetQuote;
  final double? maximumExposureQuote;
  final double? estimatedEntryFillPrice;
  final double? estimatedStopFillPrice;
  final double? quantity;
  final double? positionNotionalQuote;
  final double? grossStopLossQuote;
  final double? slippageImpactQuote;
  final double? estimatedFeesAtStopQuote;
  final double? maximumLossAfterCostsQuote;
  final List<StrategyTargetNetEstimate> targets;

  bool get isSized => state == StrategyRiskSizingState.sized;
}

/// Research-only position sizing with adverse entry/exit slippage and
/// commission on both sides. This class never submits or manages orders.
///
/// It does not fetch exchange lot filters, fee tiers, taxes, borrow/funding
/// costs or account restrictions; callers must supply current assumptions.
class StrategyRiskEngine {
  const StrategyRiskEngine();

  StrategyRiskSizingResult calculate({
    required StrategyDirection direction,
    required StrategyPricePlan plan,
    required double accountEquityQuote,
    required StrategyPositionRiskPolicy policy,
    required StrategyTradingCostModel costs,
  }) {
    if (direction == StrategyDirection.none) {
      return const StrategyRiskSizingResult.rejected(
        'لا يمكن حساب حجم مركز دون اتجاه بحثي محدد.',
      );
    }
    if (!_isPositiveFinite(accountEquityQuote)) {
      return const StrategyRiskSizingResult.rejected(
        'رأس المال بعملة التسعير يجب أن يكون رقماً موجباً وصالحاً.',
      );
    }

    final invalidPlanReason = _validatePlan(direction, plan);
    if (invalidPlanReason != null) {
      return StrategyRiskSizingResult.rejected(invalidPlanReason);
    }

    final entry = plan.referenceEntryPrice;
    final stop = plan.stopLoss;
    final isLong = direction == StrategyDirection.long;
    final slippage = costs.slippageRate;
    final fee = costs.feeRate;

    final entryFill = isLong ? entry * (1 + slippage) : entry * (1 - slippage);
    final stopFill = isLong ? stop * (1 - slippage) : stop * (1 + slippage);
    final grossLossPerUnit =
        isLong ? entryFill - stopFill : stopFill - entryFill;
    final feesPerUnit = (entryFill + stopFill) * fee;
    final slippageImpactPerUnit =
        (entryFill - entry).abs() + (stopFill - stop).abs();
    final maximumLossPerUnit = grossLossPerUnit + feesPerUnit;

    if (!_isPositiveFinite(entryFill) ||
        !_isPositiveFinite(stopFill) ||
        !_isPositiveFinite(grossLossPerUnit) ||
        !_isPositiveFinite(maximumLossPerUnit) ||
        !feesPerUnit.isFinite ||
        !slippageImpactPerUnit.isFinite) {
      return const StrategyRiskSizingResult.rejected(
        'تعذر حساب خسارة الوقف بعد التكاليف بصورة آمنة.',
      );
    }

    final riskBudget =
        accountEquityQuote * policy.riskPercentOfEquity / 100;
    final maximumExposure =
        accountEquityQuote * policy.maximumExposurePercentOfEquity / 100;
    if (!_isPositiveFinite(riskBudget) ||
        !_isPositiveFinite(maximumExposure)) {
      return const StrategyRiskSizingResult.rejected(
        'ميزانية المخاطرة أو حد التعرض غير صالح.',
      );
    }

    final quantityByRisk = riskBudget / maximumLossPerUnit;
    final quantityByExposure = maximumExposure / entryFill;
    final allowedQuantity = quantityByRisk < quantityByExposure
        ? quantityByRisk
        : quantityByExposure;
    if (!_isPositiveFinite(allowedQuantity)) {
      return const StrategyRiskSizingResult.rejected(
        'حجم المركز النظري غير صالح.',
      );
    }

    // Round down to the lot step; never round upward into excess risk.
    final stepCount = (allowedQuantity / policy.quantityStep).floor();
    final quantity = stepCount * policy.quantityStep;
    if (!_isPositiveFinite(quantity) ||
        quantity + policy.quantityStep * 1e-9 < policy.minimumQuantity) {
      return const StrategyRiskSizingResult.rejected(
        'الحجم الناتج أقل من الحد الأدنى للكمية بعد التقريب إلى خطوة السوق.',
      );
    }

    final positionNotional = quantity * entryFill;
    final grossStopLoss = quantity * grossLossPerUnit;
    final slippageImpact = quantity * slippageImpactPerUnit;
    final estimatedFeesAtStop = quantity * feesPerUnit;
    final maximumLossAfterCosts = grossStopLoss + estimatedFeesAtStop;
    final exposureTolerance = maximumExposure * 1e-10;
    final riskTolerance = riskBudget * 1e-10;
    if (!positionNotional.isFinite ||
        !maximumLossAfterCosts.isFinite ||
        positionNotional > maximumExposure + exposureTolerance ||
        maximumLossAfterCosts > riskBudget + riskTolerance) {
      return const StrategyRiskSizingResult.rejected(
        'الحجم بعد التقريب يتجاوز حد التعرض أو ميزانية المخاطرة.',
      );
    }

    final estimates = <StrategyTargetNetEstimate>[];
    for (final target in plan.targets) {
      final exitFill =
          isLong ? target.price * (1 - slippage) : target.price * (1 + slippage);
      final grossPerUnit =
          isLong ? exitFill - entryFill : entryFill - exitFill;
      final feesForTarget = (entryFill + exitFill) * fee;
      final grossProfit = grossPerUnit * quantity;
      final targetFees = feesForTarget * quantity;
      final netProfit = grossProfit - targetFees;
      final netR = netProfit / maximumLossAfterCosts;
      if (!_isPositiveFinite(exitFill) ||
          !grossPerUnit.isFinite ||
          !feesForTarget.isFinite ||
          !grossProfit.isFinite ||
          !targetFees.isFinite ||
          !netProfit.isFinite ||
          !netR.isFinite) {
        return const StrategyRiskSizingResult.rejected(
          'تعذر حساب سيناريو أحد الأهداف بعد التكاليف.',
        );
      }
      estimates.add(
        StrategyTargetNetEstimate(
          target: target,
          estimatedExitFillPrice: exitFill,
          grossProfitQuote: grossProfit,
          estimatedFeesQuote: targetFees,
          estimatedNetProfitQuote: netProfit,
          netMultipleR: netR,
        ),
      );
    }

    return StrategyRiskSizingResult(
      state: StrategyRiskSizingState.sized,
      reason:
          'حساب نظري فقط باستخدام افتراضات الرسوم والانزلاق المدخلة؛ لا يمثل أمراً أو سعراً مضموناً.',
      accountEquityQuote: accountEquityQuote,
      riskBudgetQuote: riskBudget,
      maximumExposureQuote: maximumExposure,
      estimatedEntryFillPrice: entryFill,
      estimatedStopFillPrice: stopFill,
      quantity: quantity,
      positionNotionalQuote: positionNotional,
      grossStopLossQuote: grossStopLoss,
      slippageImpactQuote: slippageImpact,
      estimatedFeesAtStopQuote: estimatedFeesAtStop,
      maximumLossAfterCostsQuote: maximumLossAfterCosts,
      targets: List.unmodifiable(estimates),
    );
  }

  String? _validatePlan(
    StrategyDirection direction,
    StrategyPricePlan plan,
  ) {
    final entry = plan.referenceEntryPrice;
    final stop = plan.stopLoss;
    if (!_isPositiveFinite(entry) ||
        !_isPositiveFinite(plan.effectiveEntryZoneLowerBound) ||
        !_isPositiveFinite(plan.effectiveEntryZoneUpperBound) ||
        plan.effectiveEntryZoneLowerBound > plan.effectiveEntryZoneUpperBound ||
        entry < plan.effectiveEntryZoneLowerBound ||
        entry > plan.effectiveEntryZoneUpperBound ||
        !_isPositiveFinite(stop) ||
        !_isPositiveFinite(plan.riskDistance) ||
        !_isPositiveFinite(plan.riskDistanceAtr)) {
      return 'خطة السعر تحتوي على قيمة غير موجبة أو غير منتهية.';
    }

    final expectedDistance = (entry - stop).abs();
    final tolerance = math.max(entry, stop) * 1e-8;
    if ((expectedDistance - plan.riskDistance).abs() > tolerance) {
      return 'مسافة المخاطرة لا تتطابق مع سعر الدخول ووقف الخسارة.';
    }
    if ((direction == StrategyDirection.long &&
            stop >= plan.effectiveEntryZoneLowerBound) ||
        (direction == StrategyDirection.short &&
            stop <= plan.effectiveEntryZoneUpperBound)) {
      return 'وقف الخسارة يقع في جهة غير صحيحة بالنسبة للاتجاه.';
    }
    if (plan.targets.isEmpty) return 'لا توجد أهداف سعرية قابلة للتقييم.';

    var previousMultiple = 0.0;
    var previousTargetPrice = entry;
    for (final target in plan.targets) {
      if (!_isPositiveFinite(target.multipleR) ||
          !_isPositiveFinite(target.price) ||
          target.multipleR <= previousMultiple) {
        return 'مضاعفات الأهداف يجب أن تكون موجبة ومتزايدة.';
      }
      final targetMovesInExpectedDirection =
          direction == StrategyDirection.long
              ? target.price > previousTargetPrice
              : target.price < previousTargetPrice;
      if (!targetMovesInExpectedDirection) {
        return 'أسعار الأهداف لا تتحرك في اتجاه الربح المتوقع.';
      }
      previousMultiple = target.multipleR;
      previousTargetPrice = target.price;
    }
    return null;
  }

  bool _isPositiveFinite(double value) => value.isFinite && value > 0;
}
