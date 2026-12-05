import 'market_interval.dart';

enum MarketAnalysisState { ready, waiting }

enum MarketRegime {
  bullishTrend,
  bearishTrend,
  range,
  transition,
}

enum MarketVolatilityRegime { low, normal, high }

enum MarketMomentum { bullish, bearish, neutral }

enum MarketStructureBias { bullish, bearish, neutral }

enum MarketStructureEvent {
  bullishBreakOfStructure,
  bearishBreakOfStructure,
  bullishChangeOfCharacter,
  bearishChangeOfCharacter,
  none,
}

enum LiquiditySweep { buySide, sellSide, none }

/// A price area built from repeated, already-confirmed swing pivots.
/// It is descriptive market context, not an automatic entry or exit level.
class MarketPriceZone {
  const MarketPriceZone({
    required this.lowerBound,
    required this.upperBound,
    required this.level,
    required this.confirmedTouches,
  });

  final double lowerBound;
  final double upperBound;
  final double level;
  final int confirmedTouches;
}

class IntervalTechnicalAnalysis {
  const IntervalTechnicalAnalysis({
    required this.interval,
    required this.state,
    required this.reason,
    required this.closedCandleCount,
    this.latestClose,
    this.ema20,
    this.ema50,
    this.ema200,
    this.rsi14,
    this.macdHistogram,
    this.atr14,
    this.atrPercent,
    this.atrBaselinePercent,
    this.regime,
    this.volatility,
    this.momentum,
    this.structureBias,
    this.structureEvent = MarketStructureEvent.none,
    this.liquiditySweep = LiquiditySweep.none,
    this.lastSwingHigh,
    this.lastSwingLow,
    this.nearestSupport,
    this.nearestResistance,
    this.volumeAboveAverage = false,
  });

  final MarketInterval interval;
  final MarketAnalysisState state;
  final String reason;
  final int closedCandleCount;
  final double? latestClose;
  final double? ema20;
  final double? ema50;
  final double? ema200;
  final double? rsi14;
  final double? macdHistogram;
  final double? atr14;
  final double? atrPercent;
  final double? atrBaselinePercent;
  final MarketRegime? regime;
  final MarketVolatilityRegime? volatility;
  final MarketMomentum? momentum;
  final MarketStructureBias? structureBias;
  final MarketStructureEvent structureEvent;
  final LiquiditySweep liquiditySweep;
  final double? lastSwingHigh;
  final double? lastSwingLow;
  final MarketPriceZone? nearestSupport;
  final MarketPriceZone? nearestResistance;
  final bool volumeAboveAverage;

  bool get isReady => state == MarketAnalysisState.ready;

  factory IntervalTechnicalAnalysis.waiting({
    required MarketInterval interval,
    required String reason,
    required int closedCandleCount,
  }) {
    return IntervalTechnicalAnalysis(
      interval: interval,
      state: MarketAnalysisState.waiting,
      reason: reason,
      closedCandleCount: closedCandleCount,
    );
  }
}

class MultiTimeframeMarketAnalysis {
  MultiTimeframeMarketAnalysis({
    required Map<MarketInterval, IntervalTechnicalAnalysis> intervals,
  }) : intervals = Map.unmodifiable(intervals);

  final Map<MarketInterval, IntervalTechnicalAnalysis> intervals;

  int get readyCount => intervals.values.where((value) => value.isReady).length;

  bool get hasAnyReadyInterval => readyCount > 0;

  bool get allIntervalsReady =>
      readyCount == MarketInterval.values.length;

  List<MarketInterval> get readyIntervals => [
        for (final interval in MarketInterval.values)
          if (intervals[interval]?.isReady ?? false) interval,
      ];

  String get trendAlignmentLabel {
    if (readyCount < 2) return 'بيانات غير كافية لمقارنة الأطر الزمنية';
    final ready = intervals.values.where((value) => value.isReady);
    final bullish = ready
        .where((value) => value.regime == MarketRegime.bullishTrend)
        .length;
    final bearish = ready
        .where((value) => value.regime == MarketRegime.bearishTrend)
        .length;
    final ranging = ready
        .where((value) => value.regime == MarketRegime.range)
        .length;

    if (bullish == readyCount) return 'توافق اتجاه صاعد عبر الأطر الجاهزة';
    if (bearish == readyCount) return 'توافق اتجاه هابط عبر الأطر الجاهزة';
    if (ranging == readyCount) return 'تماسك متزامن عبر الأطر الجاهزة';
    if (bullish > 0 && bearish > 0) return 'تعارض اتجاهات بين الأطر الزمنية';
    return 'لا يوجد اتجاه موحد بين الأطر الجاهزة';
  }
}
