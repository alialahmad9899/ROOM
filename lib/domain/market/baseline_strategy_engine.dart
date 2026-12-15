import 'market_interval.dart';
import 'strategy_assessment.dart';
import 'technical_market_analysis.dart';

class BaselineStrategyPolicy {
  BaselineStrategyPolicy({
    this.trendStopAtrMultiple = 1.5,
    this.meanReversionStopAtrMultiple = 1.2,
    this.stopBufferAtrMultiple = 0.15,
    this.zoneProximityAtrMultiple = 0.5,
    this.maximumStopDistanceAtr = 4,
    this.minimumZoneTouches = 2,
    this.minimumLongTrendRsi = 50,
    this.maximumLongTrendRsi = 75,
    this.minimumShortTrendRsi = 25,
    this.maximumShortTrendRsi = 50,
    this.maximumMeanReversionLongRsi = 35,
    this.minimumMeanReversionShortRsi = 65,
    Iterable<double> targetMultiplesR = const [1, 2, 3],
  }) : targetMultiplesR = List.unmodifiable(targetMultiplesR) {
    final positive = [
      trendStopAtrMultiple,
      meanReversionStopAtrMultiple,
      maximumStopDistanceAtr,
    ];
    if (positive.any((value) => !value.isFinite || value <= 0)) {
      throw ArgumentError('ATR risk multiples must be finite and positive.');
    }
    final nonNegative = [
      stopBufferAtrMultiple,
      zoneProximityAtrMultiple,
    ];
    if (nonNegative.any((value) => !value.isFinite || value < 0)) {
      throw ArgumentError('ATR buffer and proximity multiples must be finite and non-negative.');
    }
    if (minimumZoneTouches < 2) {
      throw ArgumentError.value(minimumZoneTouches, 'minimumZoneTouches');
    }
    if (minimumLongTrendRsi < 0 ||
        maximumLongTrendRsi > 100 ||
        minimumLongTrendRsi >= maximumLongTrendRsi ||
        minimumShortTrendRsi < 0 ||
        maximumShortTrendRsi > 100 ||
        minimumShortTrendRsi >= maximumShortTrendRsi ||
        maximumMeanReversionLongRsi <= 0 ||
        maximumMeanReversionLongRsi >= 50 ||
        minimumMeanReversionShortRsi <= 50 ||
        minimumMeanReversionShortRsi >= 100) {
      throw ArgumentError('RSI thresholds must be ordered within 0..100.');
    }
    if (this.targetMultiplesR.isEmpty ||
        this.targetMultiplesR.any((value) => !value.isFinite || value <= 0) ||
        this.targetMultiplesR.toSet().length != this.targetMultiplesR.length ||
        !_isStrictlyIncreasing(this.targetMultiplesR)) {
      throw ArgumentError('Target R multiples must be unique, positive and increasing.');
    }
  }

  final double trendStopAtrMultiple;
  final double meanReversionStopAtrMultiple;
  final double stopBufferAtrMultiple;
  final double zoneProximityAtrMultiple;
  final double maximumStopDistanceAtr;
  final int minimumZoneTouches;
  final double minimumLongTrendRsi;
  final double maximumLongTrendRsi;
  final double minimumShortTrendRsi;
  final double maximumShortTrendRsi;
  final double maximumMeanReversionLongRsi;
  final double minimumMeanReversionShortRsi;
  final List<double> targetMultiplesR;

  static bool _isStrictlyIncreasing(List<double> values) {
    for (var index = 1; index < values.length; index++) {
      if (values[index] <= values[index - 1]) return false;
    }
    return true;
  }
}

/// Deterministic research-only baseline strategies.
///
/// These assessments are not live recommendations. They intentionally do not
/// assign Medium/Strong labels or publish BUY/SELL until point-in-time
/// backtesting, execution costs, risk validation and calibration are passed.
class BaselineStrategyEngine {
  BaselineStrategyEngine({BaselineStrategyPolicy? policy})
      : policy = policy ?? BaselineStrategyPolicy();

  final BaselineStrategyPolicy policy;

  List<StrategyAssessment> assessBoth({
    required MultiTimeframeMarketAnalysis market,
    required MarketInterval executionInterval,
  }) {
    return [
      assessTrendFollowing(
        market: market,
        executionInterval: executionInterval,
      ),
      assessMeanReversion(
        market: market,
        executionInterval: executionInterval,
      ),
    ];
  }

  StrategyAssessment assessTrendFollowing({
    required MultiTimeframeMarketAnalysis market,
    required MarketInterval executionInterval,
  }) {
    final execution = market.intervals[executionInterval];
    if (execution == null || !execution.isReady) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'بيانات إطار التنفيذ غير جاهزة.',
      );
    }
    if (executionInterval != MarketInterval.fifteenMinutes &&
        executionInterval != MarketInterval.oneHour) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'تُقيّم استراتيجية الاتجاه حالياً على 15 دقيقة أو ساعة فقط.',
      );
    }

    final fourHours = market.intervals[MarketInterval.fourHours];
    final daily = market.intervals[MarketInterval.oneDay];
    if (fourHours == null ||
        daily == null ||
        !fourHours.isReady ||
        !daily.isReady) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'تحتاج الاستراتيجية إلى بيانات جاهزة على 4 ساعات واليومي لتأكيد الاتجاه الأعلى.',
      );
    }

    final higherRegimes = [fourHours.regime, daily.regime];
    final higherBullish = higherRegimes.every(
      (value) => value == MarketRegime.bullishTrend,
    );
    final higherBearish = higherRegimes.every(
      (value) => value == MarketRegime.bearishTrend,
    );
    if (!higherBullish && !higherBearish) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'لا يوجد توافق اتجاهي كافٍ بين 4 ساعات واليومي.',
      );
    }

    final direction = higherBullish
        ? StrategyDirection.long
        : StrategyDirection.short;
    final expectedRegime = higherBullish
        ? MarketRegime.bullishTrend
        : MarketRegime.bearishTrend;
    final expectedMomentum = higherBullish
        ? MarketMomentum.bullish
        : MarketMomentum.bearish;
    final expectedStructure = higherBullish
        ? MarketStructureBias.bullish
        : MarketStructureBias.bearish;
    final rsi = execution.rsi14;
    if (execution.regime != expectedRegime ||
        execution.momentum != expectedMomentum ||
        execution.structureBias != expectedStructure ||
        rsi == null ||
        (higherBullish &&
            (rsi < policy.minimumLongTrendRsi ||
                rsi > policy.maximumLongTrendRsi)) ||
        (higherBearish &&
            (rsi < policy.minimumShortTrendRsi ||
                rsi > policy.maximumShortTrendRsi))) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'إطار التنفيذ لا يؤكد الاتجاه والزخم والبنية معاً؛ تبقى الحالة انتظاراً.',
      );
    }

    final plan = _buildPlan(
      execution: execution,
      direction: direction,
      stopDistanceAtrMultiple: policy.trendStopAtrMultiple,
      swingPrice: direction == StrategyDirection.long
          ? execution.lastSwingLow
          : execution.lastSwingHigh,
    );
    if (plan == null) {
      return _wait(
        BaselineStrategyKind.trendFollowing,
        executionInterval,
        'وقف الخسارة المقترح غير صالح أو أبعد من حد المخاطرة الأولي.',
      );
    }

    return _candidate(
      strategy: BaselineStrategyKind.trendFollowing,
      interval: executionInterval,
      direction: direction,
      reason: 'مرشح بحثي: اتجاه 4 ساعات واليومي متوافق، وإطار التنفيذ يؤكد الزخم والبنية.',
      evidence: [
        'اتجاه 4 ساعات واليومي متوافق',
        'اتجاه إطار التنفيذ متوافق مع الإطارين الأعلى',
        'الزخم والبنية السوقية يؤيدان الاتجاه',
        'RSI ضمن نطاق المتابعة الأولي',
      ],
      plan: plan,
    );
  }

  StrategyAssessment assessMeanReversion({
    required MultiTimeframeMarketAnalysis market,
    required MarketInterval executionInterval,
  }) {
    final execution = market.intervals[executionInterval];
    if (execution == null || !execution.isReady) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'بيانات إطار التنفيذ غير جاهزة.',
      );
    }
    if (executionInterval != MarketInterval.fifteenMinutes &&
        executionInterval != MarketInterval.oneHour) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'تُقيّم استراتيجية العودة إلى المتوسط حالياً على 15 دقيقة أو ساعة فقط.',
      );
    }

    final fourHours = market.intervals[MarketInterval.fourHours];
    final daily = market.intervals[MarketInterval.oneDay];
    if (fourHours == null ||
        daily == null ||
        !fourHours.isReady ||
        !daily.isReady) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'تحتاج الاستراتيجية إلى بيانات جاهزة على 4 ساعات واليومي.',
      );
    }

    final alignedHigherTrend =
        (fourHours.regime == MarketRegime.bullishTrend &&
                daily.regime == MarketRegime.bullishTrend) ||
            (fourHours.regime == MarketRegime.bearishTrend &&
                daily.regime == MarketRegime.bearishTrend);
    if (alignedHigherTrend) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'الاتجاه الأعلى متوافق بقوة؛ لا نعاكسه باستراتيجية العودة إلى المتوسط.',
      );
    }
    if (execution.regime != MarketRegime.range ||
        execution.volatility == MarketVolatilityRegime.high) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'العودة إلى المتوسط تتطلب نطاقاً واضحاً وتذبذباً غير مرتفع.',
      );
    }

    final entry = execution.latestClose;
    final atr = execution.atr14;
    final rsi = execution.rsi14;
    if (!_isPositiveFinite(entry) ||
        !_isPositiveFinite(atr) ||
        rsi == null ||
        !rsi.isFinite) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'بيانات السعر أو ATR أو RSI غير مكتملة.',
      );
    }

    final support = execution.nearestSupport;
    final resistance = execution.nearestResistance;
    final longGap = support == null ? null : entry! - support.upperBound;
    final shortGap = resistance == null ? null : resistance.lowerBound - entry!;
    final longEligible = support != null &&
        support.confirmedTouches >= policy.minimumZoneTouches &&
        longGap != null &&
        longGap >= 0 &&
        longGap <= atr! * policy.zoneProximityAtrMultiple &&
        rsi <= policy.maximumMeanReversionLongRsi;
    final shortEligible = resistance != null &&
        resistance.confirmedTouches >= policy.minimumZoneTouches &&
        shortGap != null &&
        shortGap >= 0 &&
        shortGap <= atr! * policy.zoneProximityAtrMultiple &&
        rsi >= policy.minimumMeanReversionShortRsi;

    if (!longEligible && !shortEligible) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'لا يوجد ارتداد مرشح قرب دعم أو مقاومة مؤكدة مع RSI متطرف.',
      );
    }
    if (longEligible && shortEligible && longGap == shortGap) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'السعر قريب من جانبي النطاق؛ لا توجد أفضلية واضحة.',
      );
    }

    final direction = longEligible &&
            (!shortEligible || longGap < shortGap)
        ? StrategyDirection.long
        : StrategyDirection.short;
    final plan = _buildPlan(
      execution: execution,
      direction: direction,
      stopDistanceAtrMultiple: policy.meanReversionStopAtrMultiple,
      support: direction == StrategyDirection.long ? support : null,
      resistance: direction == StrategyDirection.short ? resistance : null,
    );
    if (plan == null) {
      return _wait(
        BaselineStrategyKind.meanReversion,
        executionInterval,
        'وقف الخسارة المقترح غير صالح أو أبعد من حد المخاطرة الأولي.',
      );
    }

    return _candidate(
      strategy: BaselineStrategyKind.meanReversion,
      interval: executionInterval,
      direction: direction,
      reason: 'مرشح بحثي: السعر قريب من منطقة محورية مؤكدة وRSI متطرف داخل نطاق.',
      evidence: [
        'إطار التنفيذ مصنف كسوق جانبي',
        direction == StrategyDirection.long
            ? 'قرب دعم مؤكد بعدة لمسات'
            : 'قرب مقاومة مؤكدة بعدة لمسات',
        direction == StrategyDirection.long
            ? 'RSI في منطقة تشبع بيعي أولية'
            : 'RSI في منطقة تشبع شرائي أولية',
        'لا يوجد توافق اتجاهي أعلى يبرر منع سيناريو العودة إلى المتوسط',
      ],
      plan: plan,
    );
  }

  StrategyPricePlan? _buildPlan({
    required IntervalTechnicalAnalysis execution,
    required StrategyDirection direction,
    required double stopDistanceAtrMultiple,
    double? swingPrice,
    MarketPriceZone? support,
    MarketPriceZone? resistance,
  }) {
    final entry = execution.latestClose;
    final atr = execution.atr14;
    if (!_isPositiveFinite(entry) || !_isPositiveFinite(atr)) return null;

    final entryPrice = entry!;
    final atrValue = atr!;
    final buffer = atrValue * policy.stopBufferAtrMultiple;
    final swing = swingPrice;
    late final double stop;
    if (direction == StrategyDirection.long) {
      var minimumDistance = atrValue * stopDistanceAtrMultiple;
      if (swing != null &&
          swing.isFinite &&
          swing > 0 &&
          swing < entryPrice) {
        final swingDistance = entryPrice - swing;
        if (swingDistance > minimumDistance) {
          minimumDistance = swingDistance;
        }
      }
      if (support != null) {
        final belowZone = entryPrice - (support.lowerBound - buffer);
        if (belowZone > minimumDistance) minimumDistance = belowZone;
      }
      stop = entryPrice - minimumDistance - buffer;
    } else if (direction == StrategyDirection.short) {
      var minimumDistance = atrValue * stopDistanceAtrMultiple;
      if (swing != null &&
          swing.isFinite &&
          swing > entryPrice) {
        final swingDistance = swing - entryPrice;
        if (swingDistance > minimumDistance) {
          minimumDistance = swingDistance;
        }
      }
      if (resistance != null) {
        final aboveZone = resistance.upperBound + buffer - entryPrice;
        if (aboveZone > minimumDistance) minimumDistance = aboveZone;
      }
      stop = entryPrice + minimumDistance + buffer;
    } else {
      return null;
    }

    final riskDistance = (entryPrice - stop).abs();
    final riskDistanceAtr = riskDistance / atrValue;
    if (!_isPositiveFinite(stop) ||
        !_isPositiveFinite(riskDistance) ||
        !riskDistanceAtr.isFinite ||
        riskDistanceAtr > policy.maximumStopDistanceAtr) {
      return null;
    }

    final targets = policy.targetMultiplesR
        .map(
          (multipleR) => StrategyPriceTarget(
            multipleR: multipleR,
            price: direction == StrategyDirection.long
                ? entryPrice + riskDistance * multipleR
                : entryPrice - riskDistance * multipleR,
          ),
        )
        .toList(growable: false);
    if (targets.any((target) => !_isPositiveFinite(target.price))) return null;

    return StrategyPricePlan(
      referenceEntryPrice: entryPrice,
      stopLoss: stop,
      riskDistance: riskDistance,
      riskDistanceAtr: riskDistanceAtr,
      targets: targets,
    );
  }

  StrategyAssessment _candidate({
    required BaselineStrategyKind strategy,
    required MarketInterval interval,
    required StrategyDirection direction,
    required String reason,
    required Iterable<String> evidence,
    required StrategyPricePlan plan,
  }) {
    return StrategyAssessment(
      strategy: strategy,
      interval: interval,
      direction: direction,
      status: StrategyAssessmentStatus.monitoring,
      reason: reason,
      evidence: evidence,
      pricePlan: plan,
    );
  }

  StrategyAssessment _wait(
    BaselineStrategyKind strategy,
    MarketInterval interval,
    String reason,
  ) {
    return StrategyAssessment.waiting(
      strategy: strategy,
      interval: interval,
      reason: reason,
    );
  }

  static bool _isPositiveFinite(double? value) =>
      value != null && value.isFinite && value > 0;
}
