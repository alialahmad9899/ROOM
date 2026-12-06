import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/strategy_risk_engine.dart';

void main() {
  const longPlan = StrategyPricePlan(
    referenceEntryPrice: 100,
    stopLoss: 95,
    riskDistance: 5,
    riskDistanceAtr: 2.5,
    targets: [
      StrategyPriceTarget(multipleR: 1, price: 105),
      StrategyPriceTarget(multipleR: 2, price: 110),
      StrategyPriceTarget(multipleR: 3, price: 115),
    ],
  );
  const shortPlan = StrategyPricePlan(
    referenceEntryPrice: 100,
    stopLoss: 105,
    riskDistance: 5,
    riskDistanceAtr: 2.5,
    targets: [
      StrategyPriceTarget(multipleR: 1, price: 95),
      StrategyPriceTarget(multipleR: 2, price: 90),
      StrategyPriceTarget(multipleR: 3, price: 85),
    ],
  );
  final costs = StrategyTradingCostModel(
    feeBasisPointsPerSide: 10,
    slippageBasisPointsPerSide: 5,
  );
  final policy = StrategyPositionRiskPolicy(
    riskPercentOfEquity: 1,
    maximumExposurePercentOfEquity: 100,
    minimumQuantity: 0.001,
    quantityStep: 0.001,
  );
  const engine = StrategyRiskEngine();

  test('sizes a long position using stop loss, both-side costs and lot step', () {
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: longPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isTrue);
    expect(result.estimatedEntryFillPrice, closeTo(100.05, 1e-9));
    expect(result.estimatedStopFillPrice, closeTo(94.9525, 1e-9));
    expect(result.riskBudgetQuote, closeTo(100, 1e-9));
    final steps = result.quantity! / 0.001;
    expect(steps, closeTo(steps.roundToDouble(), 1e-8));
    expect(result.maximumLossAfterCostsQuote, lessThanOrEqualTo(100));
    expect(result.estimatedFeesAtStopQuote, greaterThan(0));
    expect(result.slippageImpactQuote, greaterThan(0));
    expect(result.targets, hasLength(3));
    expect(result.targets.first.netMultipleR, lessThan(1));
    expect(
      result.targets.last.netMultipleR,
      greaterThan(result.targets.first.netMultipleR),
    );
  });

  test('sizes a short research scenario with adverse buyback slippage', () {
    final result = engine.calculate(
      direction: StrategyDirection.short,
      plan: shortPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isTrue);
    expect(result.estimatedEntryFillPrice, closeTo(99.95, 1e-9));
    expect(result.estimatedStopFillPrice, closeTo(105.0525, 1e-9));
    expect(result.maximumLossAfterCostsQuote, lessThanOrEqualTo(100));
    expect(result.targets.first.estimatedExitFillPrice, greaterThan(95));
    expect(result.targets.first.estimatedNetProfitQuote, greaterThan(0));
  });

  test('caps quantity by maximum unleveraged exposure', () {
    final exposurePolicy = StrategyPositionRiskPolicy(
      riskPercentOfEquity: 5,
      maximumExposurePercentOfEquity: 10,
      minimumQuantity: 0.001,
      quantityStep: 0.001,
    );
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: longPlan,
      accountEquityQuote: 10000,
      policy: exposurePolicy,
      costs: costs,
    );

    expect(result.isSized, isTrue);
    expect(result.positionNotionalQuote, lessThanOrEqualTo(1000));
    expect(
      result.maximumLossAfterCostsQuote,
      lessThan(result.riskBudgetQuote!),
    );
  });

  test('rejects a size that rounds below the market minimum quantity', () {
    final strictMinimum = StrategyPositionRiskPolicy(
      riskPercentOfEquity: 0.01,
      maximumExposurePercentOfEquity: 100,
      minimumQuantity: 1,
      quantityStep: 1,
    );
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: longPlan,
      accountEquityQuote: 10000,
      policy: strictMinimum,
      costs: costs,
    );

    expect(result.isSized, isFalse);
    expect(result.reason, contains('الحد الأدنى'));
  });

  test('rejects a plan whose declared risk distance is inconsistent', () {
    const invalidPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      stopLoss: 95,
      riskDistance: 4,
      riskDistanceAtr: 2,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: invalidPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isFalse);
    expect(result.reason, contains('لا تتطابق'));
  });

  test('rejects a stop on the wrong side of the entry', () {
    const invalidPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      stopLoss: 101,
      riskDistance: 1,
      riskDistanceAtr: 0.5,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: invalidPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isFalse);
    expect(result.reason, contains('جهة غير صحيحة'));
  });

  test('rejects bearish targets that do not move below entry', () {
    const invalidPlan = StrategyPricePlan(
      referenceEntryPrice: 100,
      stopLoss: 105,
      riskDistance: 5,
      riskDistanceAtr: 2.5,
      targets: [StrategyPriceTarget(multipleR: 1, price: 105)],
    );
    final result = engine.calculate(
      direction: StrategyDirection.short,
      plan: invalidPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isFalse);
    expect(result.reason, contains('الأهداف'));
  });

  test('rejects none direction and invalid account equity', () {
    final noDirection = engine.calculate(
      direction: StrategyDirection.none,
      plan: longPlan,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );
    final noEquity = engine.calculate(
      direction: StrategyDirection.long,
      plan: longPlan,
      accountEquityQuote: 0,
      policy: policy,
      costs: costs,
    );

    expect(noDirection.isSized, isFalse);
    expect(noEquity.isSized, isFalse);
  });

  test('validates fee, slippage and position limits', () {
    expect(
      () => StrategyTradingCostModel(
        feeBasisPointsPerSide: -1,
        slippageBasisPointsPerSide: 5,
      ),
      throwsArgumentError,
    );
    expect(
      () => StrategyTradingCostModel(
        feeBasisPointsPerSide: 10,
        slippageBasisPointsPerSide: 10000,
      ),
      throwsArgumentError,
    );
    expect(
      () => StrategyPositionRiskPolicy(
        riskPercentOfEquity: 6,
        maximumExposurePercentOfEquity: 100,
        minimumQuantity: 0.001,
        quantityStep: 0.001,
      ),
      throwsArgumentError,
    );
  });
  test('rejects a stop that sits inside the entry zone', () {
    const planWithWideEntryZone = StrategyPricePlan(
      referenceEntryPrice: 100,
      entryZoneLowerBound: 98,
      entryZoneUpperBound: 102,
      stopLoss: 99,
      riskDistance: 1,
      riskDistanceAtr: 0.5,
      targets: [StrategyPriceTarget(multipleR: 1, price: 101)],
    );
    final result = engine.calculate(
      direction: StrategyDirection.long,
      plan: planWithWideEntryZone,
      accountEquityQuote: 10000,
      policy: policy,
      costs: costs,
    );

    expect(result.isSized, isFalse);
    expect(result.reason, contains('جهة غير صحيحة'));
  });


}
