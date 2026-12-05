import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/baseline_strategy_engine.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/strategy_assessment.dart';
import 'package:orbit_ai/domain/market/technical_market_analysis.dart';

void main() {
  final engine = BaselineStrategyEngine();
  const executionInterval = MarketInterval.oneHour;

  IntervalTechnicalAnalysis snapshot({
    MarketRegime regime = MarketRegime.bullishTrend,
    MarketVolatilityRegime volatility = MarketVolatilityRegime.normal,
    MarketMomentum momentum = MarketMomentum.bullish,
    MarketStructureBias structure = MarketStructureBias.bullish,
    double price = 100,
    double atr = 2,
    double rsi = 60,
    double? swingHigh = 104,
    double? swingLow = 96,
    MarketInterval interval = MarketInterval.oneHour,
    MarketPriceZone? support,
    MarketPriceZone? resistance,
  }) {
    return IntervalTechnicalAnalysis(
      interval: interval,
      state: MarketAnalysisState.ready,
      reason: 'ready',
      closedCandleCount: 260,
      latestClose: price,
      ema20: price + 1,
      ema50: price,
      ema200: price - 5,
      rsi14: rsi,
      macdHistogram: momentum == MarketMomentum.bullish
          ? 0.8
          : momentum == MarketMomentum.bearish
              ? -0.8
              : 0,
      atr14: atr,
      atrPercent: atr / price * 100,
      atrBaselinePercent: atr / price * 100,
      regime: regime,
      volatility: volatility,
      momentum: momentum,
      structureBias: structure,
      lastSwingHigh: swingHigh,
      lastSwingLow: swingLow,
      nearestSupport: support,
      nearestResistance: resistance,
      volumeAboveAverage: true,
    );
  }

  MultiTimeframeMarketAnalysis market({
    required IntervalTechnicalAnalysis execution,
    IntervalTechnicalAnalysis? fourHours,
    IntervalTechnicalAnalysis? daily,
  }) {
    final higherBullish = snapshot(interval: MarketInterval.fourHours);
    final higherDaily = snapshot(interval: MarketInterval.oneDay);
    return MultiTimeframeMarketAnalysis(
      intervals: {
        MarketInterval.fifteenMinutes: execution,
        MarketInterval.oneHour: execution,
        MarketInterval.fourHours: fourHours ?? higherBullish,
        MarketInterval.oneDay: daily ?? higherDaily,
      },
    );
  }

  test('trend following creates a long research candidate with R targets', () {
    final execution = snapshot();
    final result = engine.assessTrendFollowing(
      market: market(execution: execution),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isTrue);
    expect(result.direction, StrategyDirection.long);
    expect(result.status, StrategyAssessmentStatus.monitoring);
    expect(result.isPublishable, isFalse);
    expect(result.pricePlan!.referenceEntryPrice, 100);
    expect(result.pricePlan!.stopLoss, lessThan(100));
    expect(result.pricePlan!.riskDistanceAtr, lessThanOrEqualTo(4));
    expect(result.pricePlan!.targets.map((target) => target.multipleR), [1, 2, 3]);
    expect(result.pricePlan!.targets[0].price, greaterThan(100));
    expect(result.pricePlan!.targets[1].price, greaterThan(result.pricePlan!.targets[0].price));
    expect(result.pricePlan!.targets[2].price, greaterThan(result.pricePlan!.targets[1].price));
  });

  test('trend following waits when higher timeframes conflict', () {
    final result = engine.assessTrendFollowing(
      market: market(
        execution: snapshot(),
        daily: snapshot(regime: MarketRegime.bearishTrend),
      ),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isFalse);
    expect(result.direction, StrategyDirection.none);
    expect(result.reason, contains('توافق'));
  });

  test('trend following waits when execution structure or momentum disagrees', () {
    final result = engine.assessTrendFollowing(
      market: market(
        execution: snapshot(momentum: MarketMomentum.neutral),
      ),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isFalse);
    expect(result.reason, contains('لا يؤكد'));
  });

  test('trend following creates a short candidate only with bearish alignment', () {
    final bearish = snapshot(
      regime: MarketRegime.bearishTrend,
      momentum: MarketMomentum.bearish,
      structure: MarketStructureBias.bearish,
      price: 100,
      rsi: 40,
      swingHigh: 104,
      swingLow: 96,
    );
    final result = engine.assessTrendFollowing(
      market: market(execution: bearish, fourHours: bearish, daily: bearish),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isTrue);
    expect(result.direction, StrategyDirection.short);
    expect(result.pricePlan!.stopLoss, greaterThan(100));
    expect(result.pricePlan!.targets.every((target) => target.price < 100), isTrue);
  });

  test('mean reversion creates a long monitoring candidate near confirmed support', () {
    const support = MarketPriceZone(
      lowerBound: 98.8,
      upperBound: 99.5,
      level: 99.2,
      confirmedTouches: 3,
    );
    final ranging = snapshot(
      regime: MarketRegime.range,
      momentum: MarketMomentum.bearish,
      structure: MarketStructureBias.neutral,
      rsi: 30,
      support: support,
    );
    final higherRange = snapshot(regime: MarketRegime.range, interval: MarketInterval.fourHours);
    final higherDailyRange = snapshot(regime: MarketRegime.range, interval: MarketInterval.oneDay);
    final result = engine.assessMeanReversion(
      market: market(
        execution: ranging,
        fourHours: higherRange,
        daily: higherDailyRange,
      ),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isTrue);
    expect(result.direction, StrategyDirection.long);
    expect(result.pricePlan!.stopLoss, lessThan(support.lowerBound));
    expect(result.isPublishable, isFalse);
    expect(result.evidence, isNotEmpty);
  });

  test('mean reversion creates a short monitoring candidate near resistance', () {
    const resistance = MarketPriceZone(
      lowerBound: 100.5,
      upperBound: 101.2,
      level: 100.9,
      confirmedTouches: 4,
    );
    final ranging = snapshot(
      regime: MarketRegime.range,
      momentum: MarketMomentum.bullish,
      structure: MarketStructureBias.neutral,
      rsi: 70,
      resistance: resistance,
    );
    final higherRange = snapshot(regime: MarketRegime.range, interval: MarketInterval.fourHours);
    final higherDailyRange = snapshot(regime: MarketRegime.range, interval: MarketInterval.oneDay);
    final result = engine.assessMeanReversion(
      market: market(
        execution: ranging,
        fourHours: higherRange,
        daily: higherDailyRange,
      ),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isTrue);
    expect(result.direction, StrategyDirection.short);
    expect(result.pricePlan!.stopLoss, greaterThan(resistance.upperBound));
    expect(result.pricePlan!.targets.every((target) => target.price < 100), isTrue);
  });

  test('mean reversion waits during strong aligned higher-timeframe trends', () {
    const support = MarketPriceZone(
      lowerBound: 98,
      upperBound: 99,
      level: 98.5,
      confirmedTouches: 3,
    );
    final execution = snapshot(
      regime: MarketRegime.range,
      rsi: 30,
      support: support,
    );
    final higherTrend = snapshot(regime: MarketRegime.bullishTrend);
    final result = engine.assessMeanReversion(
      market: market(
        execution: execution,
        fourHours: higherTrend,
        daily: higherTrend,
      ),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isFalse);
    expect(result.reason, contains('الاتجاه الأعلى'));
  });

  test('mean reversion waits when volatility is high or zone is not confirmed', () {
    final highVolatility = engine.assessMeanReversion(
      market: market(
        execution: snapshot(
          regime: MarketRegime.range,
          volatility: MarketVolatilityRegime.high,
          rsi: 30,
          support: const MarketPriceZone(
            lowerBound: 98,
            upperBound: 99,
            level: 98.5,
            confirmedTouches: 3,
          ),
        ),
        fourHours: snapshot(regime: MarketRegime.range, interval: MarketInterval.fourHours),
        daily: snapshot(regime: MarketRegime.range, interval: MarketInterval.oneDay),
      ),
      executionInterval: executionInterval,
    );
    expect(highVolatility.isCandidate, isFalse);

    final unconfirmedZone = engine.assessMeanReversion(
      market: market(
        execution: snapshot(
          regime: MarketRegime.range,
          rsi: 30,
          support: const MarketPriceZone(
            lowerBound: 98,
            upperBound: 99,
            level: 98.5,
            confirmedTouches: 1,
          ),
        ),
        fourHours: snapshot(regime: MarketRegime.range, interval: MarketInterval.fourHours),
        daily: snapshot(regime: MarketRegime.range, interval: MarketInterval.oneDay),
      ),
      executionInterval: executionInterval,
    );
    expect(unconfirmedZone.isCandidate, isFalse);
  });

  test('both strategies wait when higher timeframe history is not ready', () {
    final execution = snapshot();
    final waiting = IntervalTechnicalAnalysis.waiting(
      interval: MarketInterval.fourHours,
      reason: 'not ready',
      closedCandleCount: 90,
    );
    final result = engine.assessBoth(
      market: market(execution: execution, fourHours: waiting),
      executionInterval: executionInterval,
    );

    expect(result, hasLength(2));
    expect(result.every((item) => !item.isCandidate), isTrue);
  });

  test('blocks candidates whose stop exceeds the configured ATR risk limit', () {
    final strictEngine = BaselineStrategyEngine(
      policy: BaselineStrategyPolicy(maximumStopDistanceAtr: 1),
    );
    final result = strictEngine.assessTrendFollowing(
      market: market(execution: snapshot()),
      executionInterval: executionInterval,
    );

    expect(result.isCandidate, isFalse);
    expect(result.reason, contains('وقف الخسارة'));
  });

  test('rejects invalid target R multiples', () {
    expect(
      () => BaselineStrategyPolicy(targetMultiplesR: [1, 1, 2]),
      throwsArgumentError,
    );
  });
}
