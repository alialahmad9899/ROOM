import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/technical_market_analysis.dart';
import 'package:orbit_ai/domain/market/technical_market_analyzer.dart';

void main() {
  const instrumentId = 'crypto.spot.binance.BTC.USDT';
  const sourceId = 'binance_spot_public';
  final analyzer = TechnicalMarketAnalyzer(
    readinessPolicy: TechnicalMarketAnalyzer.conservativeReadinessPolicy(),
  );

  List<Candle> history({
    required MarketInterval interval,
    required List<double> closes,
    int? nowMs,
    bool addOpenCandle = false,
    String dataSourceId = sourceId,
  }) {
    final step = interval.duration.inMilliseconds;
    final lastOpen = (nowMs ?? DateTime.utc(2026, 12, 5).millisecondsSinceEpoch) -
        step * (closes.length + 2);
    final values = <Candle>[];
    for (var index = 0; index < closes.length; index++) {
      final close = closes[index];
      final open = index == 0 ? close : closes[index - 1];
      values.add(
        Candle(
          symbol: 'BTCUSDT',
          instrumentId: instrumentId,
          interval: interval,
          openTimeMs: lastOpen + index * step,
          closeTimeMs: lastOpen + index * step + step - 1,
          open: open,
          high: (open > close ? open : close) + 2,
          low: (open < close ? open : close) - 2,
          close: close,
          volume: 100 + (index % 7) * 5,
          isClosed: true,
          eventTimeMs: lastOpen + index * step + step - 1,
          receivedAtMs: lastOpen + index * step + step,
          processedAtMs: lastOpen + index * step + step + 1,
          sourceClockOffsetMs: 0,
          sourceId: dataSourceId,
        ),
      );
    }

    if (addOpenCandle && values.isNotEmpty) {
      final previous = values.last;
      final nextOpenTime = previous.openTimeMs + step;
      final price = previous.close;
      values.add(
        Candle(
          symbol: previous.symbol,
          instrumentId: previous.instrumentId,
          interval: interval,
          openTimeMs: nextOpenTime,
          closeTimeMs: nextOpenTime + step - 1,
          open: price,
          high: price + 3,
          low: price - 2,
          close: price + 1,
          volume: 120,
          isClosed: false,
          eventTimeMs: nextOpenTime,
          receivedAtMs: nextOpenTime,
          processedAtMs: nextOpenTime + 1,
          sourceClockOffsetMs: 0,
          sourceId: dataSourceId,
        ),
      );
    }
    return values;
  }

  List<Candle> zoneHistory(MarketInterval interval) {
    const closes = [100.0, 102.0, 106.0, 102.0, 100.0, 98.0, 94.0, 94.0, 98.0, 100.0];
    const highs = [102.0, 104.0, 110.0, 104.0, 102.0, 100.0, 96.0, 96.0, 100.0, 102.0];
    const lows = [98.0, 100.0, 104.0, 100.0, 98.0, 96.0, 92.0, 90.0, 94.0, 98.0];
    final step = interval.duration.inMilliseconds;
    final nowMs = DateTime.utc(2026, 12, 5).millisecondsSinceEpoch;
    final lastOpen = nowMs - step * (260 + 2);
    return List.generate(260, (index) {
      final phase = index % closes.length;
      final previousClose = index == 0 ? closes[phase] : closes[(index - 1) % closes.length];
      final close = closes[phase];
      final open = previousClose;
      final openTime = lastOpen + index * step;
      return Candle(
        symbol: 'BTCUSDT',
        instrumentId: instrumentId,
        interval: interval,
        openTimeMs: openTime,
        closeTimeMs: openTime + step - 1,
        open: open,
        high: [highs[phase], open, close].reduce((a, b) => a > b ? a : b),
        low: [lows[phase], open, close].reduce((a, b) => a < b ? a : b),
        close: close,
        volume: 100 + (index % 7) * 5,
        isClosed: true,
        eventTimeMs: openTime + step - 1,
        receivedAtMs: openTime + step,
        processedAtMs: openTime + step + 1,
        sourceClockOffsetMs: 0,
        sourceId: sourceId,
      );
    });
  }

  DateTime evaluationTime(List<Candle> candles) =>
      DateTime.fromMillisecondsSinceEpoch(
        candles.where((item) => item.isClosed).last.closeTimeMs + 1000,
        isUtc: true,
      );

  IntervalTechnicalAnalysis analyze(
    MarketInterval interval,
    List<Candle> candles, {
    bool clockSynchronized = true,
  }) {
    return analyzer
        .analyze(
          instrumentId: instrumentId,
          sourceId: sourceId,
          candlesByInterval: {interval: candles},
          nowUtc: evaluationTime(candles),
          clockSynchronized: clockSynchronized,
        )
        .intervals[interval]!;
  }



  List<Candle> volatilityHistory(
    MarketInterval interval,
    List<double> halfWidths,
  ) {
    final step = interval.duration.inMilliseconds;
    final nowMs = DateTime.utc(2026, 12, 5).millisecondsSinceEpoch;
    final lastOpen = nowMs - step * (halfWidths.length + 2);
    return List.generate(halfWidths.length, (index) {
      final openTimeMs = lastOpen + index * step;
      final width = halfWidths[index];
      return Candle(
        symbol: 'BTCUSDT',
        instrumentId: instrumentId,
        interval: interval,
        openTimeMs: openTimeMs,
        closeTimeMs: openTimeMs + step - 1,
        open: 100,
        high: 100 + width,
        low: 100 - width,
        close: 100,
        volume: 100,
        isClosed: true,
        eventTimeMs: openTimeMs + step - 1,
        receivedAtMs: openTimeMs + step,
        processedAtMs: openTimeMs + step + 1,
        sourceClockOffsetMs: 0,
        sourceId: sourceId,
      );
    });
  }

  List<Candle> swingHistory(
    MarketInterval interval, {
    required double trendPerCycle,
  }) {
    final step = interval.duration.inMilliseconds;
    final nowMs = DateTime.utc(2026, 12, 5).millisecondsSinceEpoch;
    const count = 260;
    final lastOpen = nowMs - step * (count + 2);
    final values = <Candle>[];
    for (var index = 0; index < count; index++) {
      final phase = index % 20;
      final cycle = index ~/ 20;
      final close = 100 +
          cycle * trendPerCycle +
          6 * math.sin(phase * math.pi * 2 / 20);
      final open = index == 0 ? close : values.last.close;
      final openTimeMs = lastOpen + index * step;
      values.add(
        Candle(
          symbol: 'BTCUSDT',
          instrumentId: instrumentId,
          interval: interval,
          openTimeMs: openTimeMs,
          closeTimeMs: openTimeMs + step - 1,
          open: open,
          high: math.max(open, close) + (phase == 5 ? 2.0 : 0.5),
          low: math.min(open, close) - (phase == 15 ? 2.0 : 0.5),
          close: close,
          volume: 100,
          isClosed: true,
          eventTimeMs: openTimeMs + step - 1,
          receivedAtMs: openTimeMs + step,
          processedAtMs: openTimeMs + step + 1,
          sourceClockOffsetMs: 0,
          sourceId: sourceId,
        ),
      );
    }
    return values;
  }

  Candle appendCandle(
    List<Candle> previous, {
    required double close,
    double? high,
    double? low,
    double volume = 100,
  }) {
    final last = previous.last;
    final step = last.interval.duration.inMilliseconds;
    final openTimeMs = last.openTimeMs + step;
    final open = last.close;
    return Candle(
      symbol: last.symbol,
      instrumentId: last.instrumentId,
      interval: last.interval,
      openTimeMs: openTimeMs,
      closeTimeMs: openTimeMs + step - 1,
      open: open,
      high: high ?? math.max(open, close) + 0.5,
      low: low ?? math.min(open, close) - 0.5,
      close: close,
      volume: volume,
      isClosed: true,
      eventTimeMs: openTimeMs + step - 1,
      receivedAtMs: openTimeMs + step,
      processedAtMs: openTimeMs + step + 1,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
  }

  List<Candle> addPivotConfirmationBars(List<Candle> values) {
    final first = appendCandle(values, close: values.last.close);
    return [
      ...values,
      first,
      appendCandle([...values, first], close: first.close),
    ];
  }

  double? latestConfirmedPivot(
    List<Candle> candles, {
    required bool high,
  }) {
    const strength = 2;
    double? latest;
    for (var index = strength; index < candles.length - strength; index++) {
      final current = candles[index];
      var confirmed = true;
      for (var offset = 1; offset <= strength; offset++) {
        if (high) {
          if (current.high <= candles[index - offset].high ||
              current.high <= candles[index + offset].high) {
            confirmed = false;
          }
        } else if (current.low >= candles[index - offset].low ||
            current.low >= candles[index + offset].low) {
          confirmed = false;
        }
      }
      if (confirmed) latest = high ? current.high : current.low;
    }
    return latest;
  }

  List<Candle> transitionHistory(MarketInterval interval) {
    final closes = <double>[
      for (var index = 0; index < 240; index++) 40000.0 + index * 5.0,
      for (var index = 0; index < 20; index++) 41195.0 - (index + 1) * 10.0,
    ];
    return history(interval: interval, closes: closes);
  }

  test('classifies a sustained uptrend and returns finite indicators', () {
    final closes = [
      for (var index = 0; index < 260; index++)
        30000 + index * 12 + (index % 5) * 1.5,
    ];
    final result = analyze(
      MarketInterval.fifteenMinutes,
      history(interval: MarketInterval.fifteenMinutes, closes: closes),
    );

    expect(result.isReady, isTrue);
    expect(result.regime, MarketRegime.bullishTrend);
    expect(result.ema20, greaterThan(result.ema50!));
    expect(result.ema50, greaterThan(result.ema200!));
    expect(result.rsi14, inInclusiveRange(0, 100));
    expect(result.atr14, greaterThan(0));
    expect(result.atrPercent, greaterThan(0));
  });

  test('classifies a sustained downtrend', () {
    final closes = [
      for (var index = 0; index < 260; index++)
        60000.0 - index * 12 - (index % 5) * 1.5,
    ];
    final result = analyze(
      MarketInterval.oneHour,
      history(interval: MarketInterval.oneHour, closes: closes),
    );

    expect(result.isReady, isTrue);
    expect(result.regime, MarketRegime.bearishTrend);
    expect(result.ema20, lessThan(result.ema50!));
    expect(result.ema50, lessThan(result.ema200!));
  });

  test('classifies compressed averages and flat slope as a range', () {
    final values = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [
        for (var index = 0; index < 250; index++)
          40000.0 + (index.isEven ? 1.0 : -1.0),
      ],
    );
    final result = analyze(MarketInterval.fifteenMinutes, values);

    expect(result.isReady, isTrue);
    expect(result.regime, MarketRegime.range);
  });

  test('detects nearest support and resistance from repeated confirmed pivots', () {
    final candles = zoneHistory(MarketInterval.fifteenMinutes);
    final result = analyze(MarketInterval.fifteenMinutes, candles);

    expect(result.isReady, isTrue);
    expect(result.nearestSupport, isNotNull);
    expect(result.nearestResistance, isNotNull);
    expect(result.nearestSupport!.level, closeTo(90, 0.001));
    expect(result.nearestResistance!.level, closeTo(110, 0.001));
    expect(result.nearestSupport!.confirmedTouches, greaterThan(1));
    expect(result.nearestResistance!.confirmedTouches, greaterThan(1));
    expect(
      result.nearestSupport!.lowerBound,
      lessThanOrEqualTo(result.nearestSupport!.level),
    );
    expect(
      result.nearestResistance!.upperBound,
      greaterThanOrEqualTo(result.nearestResistance!.level),
    );
  });

  test('support and resistance zones remain stable across all timeframes', () {
    final supports = <double>[];
    final resistances = <double>[];

    for (final interval in MarketInterval.values) {
      final result = analyze(interval, zoneHistory(interval));

      expect(result.isReady, isTrue, reason: interval.exchangeCode);
      expect(result.nearestSupport, isNotNull, reason: interval.exchangeCode);
      expect(result.nearestResistance, isNotNull, reason: interval.exchangeCode);
      supports.add(result.nearestSupport!.level);
      resistances.add(result.nearestResistance!.level);
    }

    expect(supports.reduce((a, b) => a < b ? a : b), closeTo(90, 0.001));
    expect(supports.reduce((a, b) => a > b ? a : b), closeTo(90, 0.001));
    expect(resistances.reduce((a, b) => a < b ? a : b), closeTo(110, 0.001));
    expect(resistances.reduce((a, b) => a > b ? a : b), closeTo(110, 0.001));
  });

  test('uses only closed candles for indicator values and count', () {
    final values = history(
      interval: MarketInterval.fourHours,
      closes: [
        for (var index = 0; index < 250; index++) 40000.0 + index * 5,
      ],
      addOpenCandle: true,
    );
    final result = analyze(MarketInterval.fourHours, values);

    expect(result.isReady, isTrue);
    expect(result.closedCandleCount, 250);
    expect(result.latestClose, values[values.length - 2].close);
  });

  test('waits instead of calculating with insufficient history', () {
    final values = history(
      interval: MarketInterval.oneDay,
      closes: [for (var index = 0; index < 180; index++) 40000.0 + index],
    );
    final result = analyze(MarketInterval.oneDay, values);

    expect(result.state, MarketAnalysisState.waiting);
    expect(result.regime, isNull);
    expect(result.reason, contains('220'));
  });

  test('blocks technical analysis when the source clock is unsynchronized', () {
    final values = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [for (var index = 0; index < 240; index++) 40000.0 + index],
    );
    final result = analyze(
      MarketInterval.fifteenMinutes,
      values,
      clockSynchronized: false,
    );

    expect(result.state, MarketAnalysisState.waiting);
    expect(result.regime, isNull);
    expect(result.reason, contains('ساعة'));
  });

  test('rejects mixed-source data before technical calculations', () {
    final good = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [for (var index = 0; index < 230; index++) 40000.0 + index],
    );
    final alternate = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [for (var index = 0; index < 230; index++) 41000.0 + index],
      dataSourceId: 'other_public_source',
    );
    final result = analyze(
      MarketInterval.fifteenMinutes,
      [...good, ...alternate],
    );

    expect(result.state, MarketAnalysisState.waiting);
    expect(result.regime, isNull);
    expect(result.reason, contains('مصدر'));
  });

  test('blocks data that contains a historical candle gap', () {
    final values = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [for (var index = 0; index < 240; index++) 40000.0 + index],
    );
    final corrupted = [...values];
    corrupted[80] = Candle(
      symbol: corrupted[80].symbol,
      instrumentId: corrupted[80].instrumentId,
      interval: corrupted[80].interval,
      openTimeMs: corrupted[80].openTimeMs + 1,
      closeTimeMs: corrupted[80].closeTimeMs + 1,
      open: corrupted[80].open,
      high: corrupted[80].high,
      low: corrupted[80].low,
      close: corrupted[80].close,
      volume: corrupted[80].volume,
      isClosed: corrupted[80].isClosed,
      eventTimeMs: corrupted[80].eventTimeMs,
      receivedAtMs: corrupted[80].receivedAtMs,
      processedAtMs: corrupted[80].processedAtMs,
      sourceClockOffsetMs: 0,
      sourceId: sourceId,
    );
    final result = analyze(MarketInterval.fifteenMinutes, corrupted);

    expect(result.state, MarketAnalysisState.waiting);
    expect(result.regime, isNull);
    expect(result.reason, contains('سلامة'));
  });

  test('refuses non-UTC evaluation timestamps', () {
    final values = history(
      interval: MarketInterval.fifteenMinutes,
      closes: [for (var index = 0; index < 230; index++) 40000.0 + index],
    );
    expect(
      () => analyzer.analyze(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: {MarketInterval.fifteenMinutes: values},
        nowUtc: evaluationTime(values).toLocal(),
        clockSynchronized: true,
      ),
      throwsArgumentError,
    );
  });

  test('provides a result for all four configured timeframes', () {
    final values = <MarketInterval, List<Candle>>{
      for (final interval in MarketInterval.values)
        interval: history(
          interval: interval,
          closes: [for (var index = 0; index < 230; index++) 40000.0 + index * 2],
          nowMs: DateTime.utc(2026, 12, 5, 12).millisecondsSinceEpoch,
        ),
    };
    final now = evaluationTime(values[MarketInterval.fifteenMinutes]!);
    final result = analyzer.analyze(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: values,
      nowUtc: now,
      clockSynchronized: true,
    );

    expect(result.intervals.keys, containsAll(MarketInterval.values));
    expect(result.readyCount, MarketInterval.values.length);
    expect(result.allIntervalsReady, isTrue);
    expect(result.trendAlignmentLabel, 'توافق اتجاه صاعد عبر الأطر الجاهزة');
  });

  test('classifies volatility expansion as high volatility', () {
    final widths = [
      ...List<double>.filled(259, 0.25),
      20.0,
    ];
    final result = analyze(
      MarketInterval.fifteenMinutes,
      volatilityHistory(MarketInterval.fifteenMinutes, widths),
    );

    expect(result.isReady, isTrue);
    expect(result.volatility, MarketVolatilityRegime.high);
    expect(result.atrPercent, greaterThan(result.atrBaselinePercent! * 1.5));
  });

  test('classifies a fast contraction after a wide range as low volatility', () {
    final widths = [
      ...List<double>.filled(245, 10),
      ...List<double>.filled(15, 0.1),
    ];
    final result = analyze(
      MarketInterval.fifteenMinutes,
      volatilityHistory(MarketInterval.fifteenMinutes, widths),
    );

    expect(result.isReady, isTrue);
    expect(result.volatility, MarketVolatilityRegime.low);
    expect(result.atrPercent, lessThan(result.atrBaselinePercent! * 0.67));
  });

  test('keeps steady volatility classified as normal', () {
    final result = analyze(
      MarketInterval.oneHour,
      volatilityHistory(
        MarketInterval.oneHour,
        List<double>.filled(260, 2),
      ),
    );

    expect(result.isReady, isTrue);
    expect(result.volatility, MarketVolatilityRegime.normal);
    expect(
      result.atrPercent,
      closeTo(result.atrBaselinePercent!, 1e-8),
    );
  });

  test('classifies an abrupt trend reversal as transition before a full new trend forms', () {
    final result = analyze(
      MarketInterval.fifteenMinutes,
      transitionHistory(MarketInterval.fifteenMinutes),
    );

    expect(result.isReady, isTrue);
    expect(result.regime, MarketRegime.transition);
  });

  test('detects bullish and bearish breaks of structure', () {
    final bullishBase = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: 2,
      ),
    );
    final bullishHigh = latestConfirmedPivot(bullishBase, high: true)!;
    final bullishClose = bullishHigh + 4;
    final bullish = analyze(
      MarketInterval.fifteenMinutes,
      [
        ...bullishBase,
        appendCandle(
          bullishBase,
          close: bullishClose,
          high: bullishClose + 1,
        ),
      ],
    );

    final bearishBase = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: -2,
      ),
    );
    final bearishLow = latestConfirmedPivot(bearishBase, high: false)!;
    final bearishClose = bearishLow - 4;
    final bearish = analyze(
      MarketInterval.fifteenMinutes,
      [
        ...bearishBase,
        appendCandle(
          bearishBase,
          close: bearishClose,
          low: bearishClose - 1,
        ),
      ],
    );

    expect(bullish.structureBias, MarketStructureBias.bullish);
    expect(
      bullish.structureEvent,
      MarketStructureEvent.bullishBreakOfStructure,
    );
    expect(bearish.structureBias, MarketStructureBias.bearish);
    expect(
      bearish.structureEvent,
      MarketStructureEvent.bearishBreakOfStructure,
    );
  });

  test('detects bullish and bearish changes of character against prior swing bias', () {
    final bearishBase = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: -2,
      ),
    );
    final bearishLastHigh =
        latestConfirmedPivot(bearishBase, high: true)!;
    final bullishReversalClose = bearishLastHigh + 4;
    final bullishChange = analyze(
      MarketInterval.fifteenMinutes,
      [
        ...bearishBase,
        appendCandle(
          bearishBase,
          close: bullishReversalClose,
          high: bullishReversalClose + 1,
        ),
      ],
    );

    final bullishBase = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: 2,
      ),
    );
    final bullishLastLow =
        latestConfirmedPivot(bullishBase, high: false)!;
    final bearishReversalClose = bullishLastLow - 4;
    final bearishChange = analyze(
      MarketInterval.fifteenMinutes,
      [
        ...bullishBase,
        appendCandle(
          bullishBase,
          close: bearishReversalClose,
          low: bearishReversalClose - 1,
        ),
      ],
    );

    expect(
      bullishChange.structureEvent,
      MarketStructureEvent.bullishChangeOfCharacter,
    );
    expect(
      bearishChange.structureEvent,
      MarketStructureEvent.bearishChangeOfCharacter,
    );
  });

  test('detects a buy-side liquidity sweep only with above-average volume', () {
    final base = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: 0,
      ),
    );
    final priorHigh = latestConfirmedPivot(base, high: true)!;
    final previousClose = base.last.close;
    final sweep = appendCandle(
      base,
      close: priorHigh - 0.5,
      high: priorHigh + 3,
      low: math.min(previousClose, priorHigh - 0.5) - 0.5,
      volume: 1000,
    );
    final result = analyze(
      MarketInterval.fifteenMinutes,
      [...base, sweep],
    );

    expect(result.isReady, isTrue);
    expect(result.volumeAboveAverage, isTrue);
    expect(result.liquiditySweep, LiquiditySweep.buySide);
  });

  test('does not confirm a liquidity sweep without volume expansion', () {
    final base = addPivotConfirmationBars(
      swingHistory(
        MarketInterval.fifteenMinutes,
        trendPerCycle: 0,
      ),
    );
    final priorHigh = latestConfirmedPivot(base, high: true)!;
    final previousClose = base.last.close;
    final sweep = appendCandle(
      base,
      close: priorHigh - 0.5,
      high: priorHigh + 3,
      low: math.min(previousClose, priorHigh - 0.5) - 0.5,
      volume: 100,
    );
    final result = analyze(
      MarketInterval.fifteenMinutes,
      [...base, sweep],
    );

    expect(result.volumeAboveAverage, isFalse);
    expect(result.liquiditySweep, LiquiditySweep.none);
  });

  test('keeps equivalent support and resistance zones stable across all timeframes', () {
    final results = {
      for (final interval in MarketInterval.values)
        interval: analyze(interval, zoneHistory(interval)),
    };

    for (final interval in MarketInterval.values) {
      final result = results[interval]!;
      expect(result.isReady, isTrue);
      expect(result.nearestSupport, isNotNull);
      expect(result.nearestResistance, isNotNull);
      expect(result.nearestSupport!.level, closeTo(90, 0.001));
      expect(result.nearestResistance!.level, closeTo(110, 0.001));
      expect(result.nearestSupport!.confirmedTouches, greaterThan(1));
      expect(result.nearestResistance!.confirmedTouches, greaterThan(1));
    }

    final reference = results[MarketInterval.fifteenMinutes]!;
    for (final interval in MarketInterval.values.skip(1)) {
      final current = results[interval]!;
      expect(
        current.nearestSupport!.level,
        closeTo(reference.nearestSupport!.level, 1e-8),
      );
      expect(
        current.nearestResistance!.level,
        closeTo(reference.nearestResistance!.level, 1e-8),
      );
      expect(
        current.nearestSupport!.confirmedTouches,
        reference.nearestSupport!.confirmedTouches,
      );
      expect(
        current.nearestResistance!.confirmedTouches,
        reference.nearestResistance!.confirmedTouches,
      );
    }
  });

}
