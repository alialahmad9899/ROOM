import 'dart:math' as math;

import 'candle.dart';
import 'candle_integrity_analyzer.dart';
import 'market_data_readiness.dart';
import 'market_interval.dart';
import 'technical_market_analysis.dart';

/// Deterministic, price-only analysis for closed candles.
///
/// These outputs describe market conditions. They are not calibrated trade
/// probabilities and do not independently authorize a BUY or SELL signal.
class TechnicalMarketAnalyzer {
  TechnicalMarketAnalyzer({
    required this.readinessPolicy,
    this.integrityAnalyzer = const CandleIntegrityAnalyzer(),
    this.minimumIndicatorCandles = 220,
    this.pivotStrength = 2,
    this.volatilityBaselineBars = 50,
    this.maximumZonePivots = 80,
  }) {
    if (minimumIndicatorCandles < 220) {
      throw ArgumentError.value(
        minimumIndicatorCandles,
        'minimumIndicatorCandles',
        'At least 220 candles are required for EMA 200 and slope context.',
      );
    }
    if (pivotStrength < 1 || pivotStrength > 5) {
      throw ArgumentError.value(pivotStrength, 'pivotStrength');
    }
    if (volatilityBaselineBars < 20) {
      throw ArgumentError.value(volatilityBaselineBars, 'volatilityBaselineBars');
    }
    if (maximumZonePivots < 10) {
      throw ArgumentError.value(maximumZonePivots, 'maximumZonePivots');
    }
  }

  final MarketDataReadinessPolicy readinessPolicy;
  final CandleIntegrityAnalyzer integrityAnalyzer;
  final int minimumIndicatorCandles;
  final int pivotStrength;
  final int volatilityBaselineBars;
  final int maximumZonePivots;

  /// Conservative startup thresholds. They are data-readiness gates, not
  /// strategy entry thresholds or claims about expected profitability.
  static MarketDataReadinessPolicy conservativeReadinessPolicy() {
    return MarketDataReadinessPolicy(
      maxClosedCandleAge: {
        MarketInterval.fifteenMinutes: const Duration(minutes: 30),
        MarketInterval.oneHour: const Duration(hours: 2),
        MarketInterval.fourHours: const Duration(hours: 8),
        MarketInterval.oneDay: const Duration(days: 2),
      },
      minimumClosedCandles: {
        for (final interval in MarketInterval.values) interval: 220,
      },
    );
  }

  MultiTimeframeMarketAnalysis analyze({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required DateTime nowUtc,
    required bool clockSynchronized,
  }) {
    final results = <MarketInterval, IntervalTechnicalAnalysis>{};

    for (final interval in MarketInterval.values) {
      final supplied = (candlesByInterval[interval] ?? const <Candle>[])
          .toList(growable: false)
        ..sort((left, right) {
          final time = left.openTimeMs.compareTo(right.openTimeMs);
          if (time != 0) return time;
          return left.eventTimeMs.compareTo(right.eventTimeMs);
        });

      final report = integrityAnalyzer.analyze(
        supplied,
        sourceClockSynchronized: clockSynchronized,
      );
      final readiness = readinessPolicy.evaluate(
        instrumentId: instrumentId,
        sourceId: sourceId,
        interval: interval,
        candles: supplied,
        nowUtc: nowUtc,
        clockSynchronized: clockSynchronized,
        integrityReport: report,
      );

      if (!readiness.isReady) {
        results[interval] = IntervalTechnicalAnalysis.waiting(
          interval: interval,
          reason: readiness.reason,
          closedCandleCount: readiness.closedCandleCount,
        );
        continue;
      }

      final closed = supplied.where((candle) => candle.isClosed).toList(
            growable: false,
          );
      if (closed.length < minimumIndicatorCandles) {
        results[interval] = IntervalTechnicalAnalysis.waiting(
          interval: interval,
          reason:
              'تحتاج المؤشرات إلى $minimumIndicatorCandles شمعة مغلقة على الأقل.',
          closedCandleCount: closed.length,
        );
        continue;
      }

      results[interval] = _analyzeReadyInterval(interval, closed);
    }

    return MultiTimeframeMarketAnalysis(intervals: results);
  }

  IntervalTechnicalAnalysis _analyzeReadyInterval(
    MarketInterval interval,
    List<Candle> candles,
  ) {
    final closes = candles.map((candle) => candle.close).toList(growable: false);
    final ema20Series = _emaSeries(closes, 20);
    final ema50Series = _emaSeries(closes, 50);
    final ema200Series = _emaSeries(closes, 200);
    final rsiSeries = _rsiSeries(closes, 14);
    final atrSeries = _atrSeries(candles, 14);
    final macd = _macdHistogram(closes);

    final latestIndex = candles.length - 1;
    final latestClose = closes.last;
    final ema20 = ema20Series.last!;
    final ema50 = ema50Series.last!;
    final ema200 = ema200Series.last!;
    final rsi14 = rsiSeries.last!;
    final atr14 = atrSeries.last!;
    final atrPercent = atr14 / latestClose * 100;
    final baselineStart = atrSeries.length > volatilityBaselineBars
        ? atrSeries.length - volatilityBaselineBars
        : 0;
    final baselineValues = <double>[];
    for (var index = baselineStart; index < atrSeries.length; index++) {
      final atr = atrSeries[index];
      if (atr != null) {
        baselineValues.add(atr / candles[index].close * 100);
      }
    }
    final baseline = _median(baselineValues);

    final slopeReferenceIndex = latestIndex - 10;
    final ema50Reference = ema50Series[slopeReferenceIndex];
    final slopeInAtr = ema50Reference == null || atr14 <= 0
        ? 0.0
        : (ema50 - ema50Reference) / atr14;

    final regime = _classifyRegime(
      latestClose: latestClose,
      ema20: ema20,
      ema50: ema50,
      ema200: ema200,
      slopeInAtr: slopeInAtr,
      atr: atr14,
    );
    final volatility = _classifyVolatility(atrPercent, baseline);
    final momentum = _classifyMomentum(
      rsi: rsi14,
      macdHistogram: macd,
    );
    final pivots = _findPivots(candles, pivotStrength);
    final structure = _classifyStructure(
      candles: candles,
      pivots: pivots,
    );
    // Compare the current closed candle with the preceding 20 candles;
    // including the current candle would dilute a volume-spike confirmation.
    final previousVolumeEnd = candles.length - 1;
    final volumeStart = previousVolumeEnd > 20 ? previousVolumeEnd - 20 : 0;
    final volumeAverage = _average(
      candles
          .getRange(volumeStart, previousVolumeEnd)
          .map((candle) => candle.volume)
          .toList(growable: false),
    );
    final volumeAboveAverage = candles.last.volume > volumeAverage;
    final liquiditySweep = _detectLiquiditySweep(
      candle: candles.last,
      pivots: pivots,
      volumeConfirmed: volumeAboveAverage,
    );
    // Only confirmed pivot lows below price and highs above price can form
    // support/resistance. The ATR-scaled tolerance keeps zones instrument-aware.
    final zoneTolerance = atr14 * 0.35;
    final nearestSupport = _nearestPriceZone(
      pivots: pivots.lows,
      currentPrice: latestClose,
      tolerance: zoneTolerance,
      isSupport: true,
    );
    final nearestResistance = _nearestPriceZone(
      pivots: pivots.highs,
      currentPrice: latestClose,
      tolerance: zoneTolerance,
      isSupport: false,
    );

    return IntervalTechnicalAnalysis(
      interval: interval,
      state: MarketAnalysisState.ready,
      reason: 'البيانات المغلقة اجتازت فحوص الجاهزية والسلامة.',
      closedCandleCount: candles.length,
      latestClose: latestClose,
      ema20: ema20,
      ema50: ema50,
      ema200: ema200,
      rsi14: rsi14,
      macdHistogram: macd,
      atr14: atr14,
      atrPercent: atrPercent,
      atrBaselinePercent: baseline,
      regime: regime,
      volatility: volatility,
      momentum: momentum,
      structureBias: structure.bias,
      structureEvent: structure.event,
      liquiditySweep: liquiditySweep,
      lastSwingHigh: pivots.highs.isEmpty ? null : pivots.highs.last.price,
      lastSwingLow: pivots.lows.isEmpty ? null : pivots.lows.last.price,
      nearestSupport: nearestSupport,
      nearestResistance: nearestResistance,
      volumeAboveAverage: volumeAboveAverage,
    );
  }

  MarketRegime _classifyRegime({
    required double latestClose,
    required double ema20,
    required double ema50,
    required double ema200,
    required double slopeInAtr,
    required double atr,
  }) {
    if (atr <= 0) return MarketRegime.transition;

    final bullish = latestClose > ema50 &&
        ema20 > ema50 &&
        ema50 > ema200 &&
        slopeInAtr >= 0.5;
    if (bullish) return MarketRegime.bullishTrend;

    final bearish = latestClose < ema50 &&
        ema20 < ema50 &&
        ema50 < ema200 &&
        slopeInAtr <= -0.5;
    if (bearish) return MarketRegime.bearishTrend;

    final compressedAverages = (ema20 - ema50).abs() / atr <= 0.2;
    final flatSlope = slopeInAtr.abs() <= 0.25;
    if (compressedAverages && flatSlope) return MarketRegime.range;

    return MarketRegime.transition;
  }

  MarketVolatilityRegime _classifyVolatility(
    double currentPercent,
    double baselinePercent,
  ) {
    if (baselinePercent <= 0) return MarketVolatilityRegime.normal;
    final ratio = currentPercent / baselinePercent;
    if (ratio >= 1.5) return MarketVolatilityRegime.high;
    if (ratio <= 0.67) return MarketVolatilityRegime.low;
    return MarketVolatilityRegime.normal;
  }

  MarketMomentum _classifyMomentum({
    required double rsi,
    required double macdHistogram,
  }) {
    if (rsi >= 55 && macdHistogram > 0) return MarketMomentum.bullish;
    if (rsi <= 45 && macdHistogram < 0) return MarketMomentum.bearish;
    return MarketMomentum.neutral;
  }

  _PivotCollection _findPivots(List<Candle> candles, int strength) {
    final highs = <_Pivot>[];
    final lows = <_Pivot>[];

    // The final 'strength' candles cannot be confirmed swing points because
    // future right-hand candles have not closed yet.
    for (var index = strength;
        index < candles.length - strength;
        index++) {
      final current = candles[index];
      var isHigh = true;
      var isLow = true;
      for (var offset = 1; offset <= strength; offset++) {
        if (current.high <= candles[index - offset].high ||
            current.high <= candles[index + offset].high) {
          isHigh = false;
        }
        if (current.low >= candles[index - offset].low ||
            current.low >= candles[index + offset].low) {
          isLow = false;
        }
      }
      if (isHigh) highs.add(_Pivot(current.high));
      if (isLow) lows.add(_Pivot(current.low));
    }

    return _PivotCollection(highs: highs, lows: lows);
  }

  _StructureResult _classifyStructure({
    required List<Candle> candles,
    required _PivotCollection pivots,
  }) {
    final bullishStructure = pivots.highs.length >= 2 &&
        pivots.lows.length >= 2 &&
        pivots.highs.last.price > pivots.highs[pivots.highs.length - 2].price &&
        pivots.lows.last.price > pivots.lows[pivots.lows.length - 2].price;
    final bearishStructure = pivots.highs.length >= 2 &&
        pivots.lows.length >= 2 &&
        pivots.highs.last.price < pivots.highs[pivots.highs.length - 2].price &&
        pivots.lows.last.price < pivots.lows[pivots.lows.length - 2].price;

    final bias = bullishStructure
        ? MarketStructureBias.bullish
        : bearishStructure
            ? MarketStructureBias.bearish
            : MarketStructureBias.neutral;

    final close = candles.last.close;
    final lastHigh = pivots.highs.isEmpty ? null : pivots.highs.last.price;
    final lastLow = pivots.lows.isEmpty ? null : pivots.lows.last.price;

    if (lastHigh != null && close > lastHigh) {
      return _StructureResult(
        bias: MarketStructureBias.bullish,
        event: bias == MarketStructureBias.bearish
            ? MarketStructureEvent.bullishChangeOfCharacter
            : MarketStructureEvent.bullishBreakOfStructure,
      );
    }
    if (lastLow != null && close < lastLow) {
      return _StructureResult(
        bias: MarketStructureBias.bearish,
        event: bias == MarketStructureBias.bullish
            ? MarketStructureEvent.bearishChangeOfCharacter
            : MarketStructureEvent.bearishBreakOfStructure,
      );
    }

    return _StructureResult(
      bias: bias,
      event: MarketStructureEvent.none,
    );
  }

  LiquiditySweep _detectLiquiditySweep({
    required Candle candle,
    required _PivotCollection pivots,
    required bool volumeConfirmed,
  }) {
    if (!volumeConfirmed || pivots.highs.isEmpty || pivots.lows.isEmpty) {
      return LiquiditySweep.none;
    }

    final swingHigh = pivots.highs.last.price;
    final swingLow = pivots.lows.last.price;
    final sweptHigh = candle.high > swingHigh && candle.close < swingHigh;
    final sweptLow = candle.low < swingLow && candle.close > swingLow;

    if (sweptHigh && !sweptLow) return LiquiditySweep.buySide;
    if (sweptLow && !sweptHigh) return LiquiditySweep.sellSide;
    return LiquiditySweep.none;
  }

  MarketPriceZone? _nearestPriceZone({
    required List<_Pivot> pivots,
    required double currentPrice,
    required double tolerance,
    required bool isSupport,
  }) {
    if (tolerance <= 0 || pivots.isEmpty) return null;

    var candidates = pivots
        .where(
          (pivot) => isSupport
              ? pivot.price < currentPrice
              : pivot.price > currentPrice,
        )
        .toList(growable: true);
    if (candidates.isEmpty) return null;

    // Keep zone construction bounded on long-running local histories.
    if (candidates.length > maximumZonePivots) {
      candidates = candidates.sublist(candidates.length - maximumZonePivots);
    }
    candidates.sort((left, right) => left.price.compareTo(right.price));

    final zones = <MarketPriceZone>[];
    var cluster = <_Pivot>[];

    void flushCluster() {
      if (cluster.isEmpty) return;
      final prices = cluster.map((pivot) => pivot.price).toList()..sort();
      final level = prices.reduce((left, right) => left + right) / prices.length;
      zones.add(
        MarketPriceZone(
          lowerBound: prices.first,
          upperBound: prices.last,
          level: level,
          confirmedTouches: prices.length,
        ),
      );
      cluster = <_Pivot>[];
    }

    for (final pivot in candidates) {
      if (cluster.isEmpty) {
        cluster.add(pivot);
        continue;
      }
      final clusterCenter = cluster
              .map((item) => item.price)
              .reduce((left, right) => left + right) /
          cluster.length;
      if ((pivot.price - clusterCenter).abs() <= tolerance) {
        cluster.add(pivot);
      } else {
        flushCluster();
        cluster.add(pivot);
      }
    }
    flushCluster();

    MarketPriceZone? nearest;
    for (final zone in zones) {
      if (isSupport) {
        if (zone.level < currentPrice &&
            (nearest == null || zone.level > nearest.level)) {
          nearest = zone;
        }
      } else if (zone.level > currentPrice &&
          (nearest == null || zone.level < nearest.level)) {
        nearest = zone;
      }
    }
    return nearest;
  }

  List<double?> _emaSeries(List<double> values, int period) {
    final result = List<double?>.filled(values.length, null);
    if (values.length < period) return result;

    var previous = _average(values.take(period).toList(growable: false));
    result[period - 1] = previous;
    final multiplier = 2 / (period + 1);

    for (var index = period; index < values.length; index++) {
      previous = (values[index] - previous) * multiplier + previous;
      result[index] = previous;
    }
    return result;
  }

  List<double?> _rsiSeries(List<double> closes, int period) {
    final result = List<double?>.filled(closes.length, null);
    if (closes.length <= period) return result;

    var averageGain = 0.0;
    var averageLoss = 0.0;
    for (var index = 1; index <= period; index++) {
      final change = closes[index] - closes[index - 1];
      if (change > 0) {
        averageGain += change;
      } else {
        averageLoss -= change;
      }
    }
    averageGain /= period;
    averageLoss /= period;
    result[period] = _rsiFromAverages(averageGain, averageLoss);

    for (var index = period + 1; index < closes.length; index++) {
      final change = closes[index] - closes[index - 1];
      final gain = change > 0 ? change : 0.0;
      final loss = change < 0 ? -change : 0.0;
      averageGain = ((averageGain * (period - 1)) + gain) / period;
      averageLoss = ((averageLoss * (period - 1)) + loss) / period;
      result[index] = _rsiFromAverages(averageGain, averageLoss);
    }
    return result;
  }

  double _rsiFromAverages(double averageGain, double averageLoss) {
    if (averageGain == 0 && averageLoss == 0) return 50;
    if (averageLoss == 0) return 100;
    final relativeStrength = averageGain / averageLoss;
    return 100 - (100 / (1 + relativeStrength));
  }

  List<double?> _atrSeries(List<Candle> candles, int period) {
    final result = List<double?>.filled(candles.length, null);
    if (candles.length <= period) return result;

    final trueRanges = List<double>.filled(candles.length, 0);
    for (var index = 0; index < candles.length; index++) {
      final current = candles[index];
      if (index == 0) {
        trueRanges[index] = current.high - current.low;
        continue;
      }
      final previousClose = candles[index - 1].close;
      trueRanges[index] = math
          .max(
            current.high - current.low,
            math.max(
              (current.high - previousClose).abs(),
              (current.low - previousClose).abs(),
            ),
          )
          .toDouble();
    }

    var atr = _average(trueRanges.skip(1).take(period).toList(growable: false));
    result[period] = atr;
    for (var index = period + 1; index < candles.length; index++) {
      atr = ((atr * (period - 1)) + trueRanges[index]) / period;
      result[index] = atr;
    }
    return result;
  }

  double _macdHistogram(List<double> closes) {
    final fast = _emaSeries(closes, 12);
    final slow = _emaSeries(closes, 26);
    final macdValues = <double>[];
    for (var index = 0; index < closes.length; index++) {
      final fastValue = fast[index];
      final slowValue = slow[index];
      if (fastValue != null && slowValue != null) {
        macdValues.add(fastValue - slowValue);
      }
    }
    final signal = _emaSeries(macdValues, 9);
    final latestMacd = macdValues.last;
    final latestSignal = signal.last;
    if (latestSignal == null) return 0;
    return latestMacd - latestSignal;
  }

  double _average(List<double> values) {
    if (values.isEmpty) return 0;
    return values.reduce((left, right) => left + right) / values.length;
  }

  double _median(List<double> values) {
    if (values.isEmpty) return 0;
    final sorted = values.toList()..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2;
  }
}

class _Pivot {
  const _Pivot(this.price);

  final double price;
}

class _PivotCollection {
  const _PivotCollection({required this.highs, required this.lows});

  final List<_Pivot> highs;
  final List<_Pivot> lows;
}

class _StructureResult {
  const _StructureResult({required this.bias, required this.event});

  final MarketStructureBias bias;
  final MarketStructureEvent event;
}
