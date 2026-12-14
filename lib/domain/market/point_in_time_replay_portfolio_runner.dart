import 'candle.dart';
import 'market_interval.dart';
import 'point_in_time_replay_entry_simulator.dart';
import 'point_in_time_replay_frame.dart';
import 'point_in_time_replay_runner.dart';
import 'point_in_time_replay_trade_simulator.dart';
import 'strategy_assessment.dart';
import 'strategy_risk_engine.dart';

enum ReplayPortfolioStepEvent {
  idle,
  candidateCaptured,
  multipleCandidatesSkipped,
  unsupportedSignalSkipped,
  waitingForEntry,
  positionOpen,
  tradeClosed,
  candidateEnded,
  equityDepleted,
  tradeLimitReached,
}

class PointInTimeReplayPortfolioStep {
  const PointInTimeReplayPortfolioStep({
    required this.index,
    required this.decisionTimeUtc,
    required this.event,
    required this.equityQuote,
    required this.closedTradeCount,
    required this.ambiguousSignalCount,
    this.activeStrategy,
    this.activeInterval,
    this.activeDirection,
    this.tradeUpdate,
    this.completedTrade,
  });

  final int index;
  final DateTime decisionTimeUtc;
  final ReplayPortfolioStepEvent event;
  final double equityQuote;
  final int closedTradeCount;
  final int ambiguousSignalCount;
  final BaselineStrategyKind? activeStrategy;
  final MarketInterval? activeInterval;
  final StrategyDirection? activeDirection;
  final PointInTimeReplayTradeResult? tradeUpdate;
  final PointInTimeReplayTradeResult? completedTrade;

  bool get hasOpenPosition => tradeUpdate?.status == ReplayTradeStatus.open;
}

class _PendingReplaySignal {
  const _PendingReplaySignal({
    required this.assessment,
    required this.signalAvailableAtUtc,
    required this.accountEquityQuote,
  });

  final StrategyAssessment assessment;
  final DateTime signalAvailableAtUtc;
  final double accountEquityQuote;
}

/// Connects point-in-time strategy decisions to a single-position research
/// portfolio. Only one candidate may be pending or open at a time. When a
/// decision contains multiple simultaneous candidates, none is selected:
/// the collision is reported instead of silently favoring one strategy.
///
/// Every later replay point rebuilds its as-of frame and re-evaluates the
/// pending candidate against bars available by that time. A closed result
/// updates quote-currency equity; open exposure blocks new candidates.
class PointInTimeReplayPortfolioRunner {
  PointInTimeReplayPortfolioRunner({
    this.frameBuilder = const PointInTimeReplayFrameBuilder(),
    PointInTimeReplayTradeSimulator? tradeSimulator,
    this.maximumDecisionPoints = 10000,
    this.maximumClosedTrades = 10000,
  }) : tradeSimulator =
            tradeSimulator ?? PointInTimeReplayTradeSimulator() {
    if (maximumDecisionPoints < 1 || maximumClosedTrades < 1) {
      throw ArgumentError('Replay portfolio caps must be positive.');
    }
  }

  final PointInTimeReplayFrameBuilder frameBuilder;
  final PointInTimeReplayTradeSimulator tradeSimulator;
  final int maximumDecisionPoints;
  final int maximumClosedTrades;

  Iterable<PointInTimeReplayPortfolioStep> run({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required Iterable<PointInTimeReplayDecision> decisions,
    required Duration availabilityDelay,
    required Duration maximumEntryWait,
    required ReplayExecutionAssumptions execution,
    required double initialEquityQuote,
    required StrategyPositionRiskPolicy positionPolicy,
    required List<double> targetExitPercentages,
  }) {
    if (instrumentId.trim().isEmpty || sourceId.trim().isEmpty) {
      throw ArgumentError('Instrument and source identifiers are required.');
    }
    if (availabilityDelay.isNegative ||
        maximumEntryWait <= Duration.zero ||
        !initialEquityQuote.isFinite ||
        initialEquityQuote <= 0) {
      throw ArgumentError('Portfolio replay configuration is invalid.');
    }
    return _run(
      instrumentId: instrumentId,
      sourceId: sourceId,
      candlesByInterval: candlesByInterval,
      decisions: decisions,
      availabilityDelay: availabilityDelay,
      maximumEntryWait: maximumEntryWait,
      execution: execution,
      initialEquityQuote: initialEquityQuote,
      positionPolicy: positionPolicy,
      targetExitPercentages: List.unmodifiable(targetExitPercentages),
    );
  }

  Iterable<PointInTimeReplayPortfolioStep> _run({
    required String instrumentId,
    required String sourceId,
    required Map<MarketInterval, Iterable<Candle>> candlesByInterval,
    required Iterable<PointInTimeReplayDecision> decisions,
    required Duration availabilityDelay,
    required Duration maximumEntryWait,
    required ReplayExecutionAssumptions execution,
    required double initialEquityQuote,
    required StrategyPositionRiskPolicy positionPolicy,
    required List<double> targetExitPercentages,
  }) sync* {
    var equity = initialEquityQuote;
    var closedTrades = 0;
    var ambiguousSignals = 0;
    var index = 0;
    DateTime? previousDecisionTime;
    _PendingReplaySignal? pending;

    for (final decision in decisions) {
      if (!decision.decisionTimeUtc.isUtc) {
        throw ArgumentError('Every portfolio decision time must be UTC.');
      }
      if (previousDecisionTime != null &&
          !decision.decisionTimeUtc.isAfter(previousDecisionTime)) {
        throw ArgumentError(
          'Portfolio decision timestamps must be strictly increasing.',
        );
      }
      if (index >= maximumDecisionPoints) {
        throw StateError(
          'Portfolio replay exceeded $maximumDecisionPoints decision points.',
        );
      }

      final frame = frameBuilder.build(
        instrumentId: instrumentId,
        sourceId: sourceId,
        candlesByInterval: candlesByInterval,
        decisionTimeUtc: decision.decisionTimeUtc,
        availabilityDelay: availabilityDelay,
      );
      _verifyDecisionFrame(decision, frame);

      var event = ReplayPortfolioStepEvent.idle;
      PointInTimeReplayTradeResult? tradeUpdate;
      PointInTimeReplayTradeResult? completedTrade;
      final wasManagingSignal = pending != null;
      final managedSignal = pending;

      if (managedSignal != null) {
        tradeUpdate = tradeSimulator.simulate(
          frame: frame,
          assessment: managedSignal.assessment,
          signalAvailableAtUtc: managedSignal.signalAvailableAtUtc,
          maximumEntryWait: maximumEntryWait,
          execution: execution,
          accountEquityQuote: managedSignal.accountEquityQuote,
          positionPolicy: positionPolicy,
          targetExitPercentages: targetExitPercentages,
        );
        switch (tradeUpdate.status) {
          case ReplayTradeStatus.open:
            event = ReplayPortfolioStepEvent.positionOpen;
            break;
          case ReplayTradeStatus.waitingForEntry:
            event = ReplayPortfolioStepEvent.waitingForEntry;
            break;
          case ReplayTradeStatus.stopped:
          case ReplayTradeStatus.targetsCompleted:
            equity += tradeUpdate.netRealizedPnlQuote;
            if (!equity.isFinite) {
              throw StateError(
                'Replay portfolio equity became non-finite after a closed trade.',
              );
            }
            event = equity <= 0
                ? ReplayPortfolioStepEvent.equityDepleted
                : ReplayPortfolioStepEvent.tradeClosed;
            closedTrades++;
            completedTrade = tradeUpdate;
            pending = null;
            break;
          case ReplayTradeStatus.noCandidate:
          case ReplayTradeStatus.unsupportedDirection:
          case ReplayTradeStatus.entryMissed:
          case ReplayTradeStatus.entryExpired:
          case ReplayTradeStatus.rejectedByRisk:
            event = ReplayPortfolioStepEvent.candidateEnded;
            pending = null;
            break;
        }
      }

      // Never replace a resolved signal on the same decision point.
      if (!wasManagingSignal && pending == null) {
        if (equity <= 0) {
          event = ReplayPortfolioStepEvent.equityDepleted;
        } else if (closedTrades >= maximumClosedTrades) {
          event = ReplayPortfolioStepEvent.tradeLimitReached;
        } else {
          final candidates = decision.assessments
              .where((assessment) => assessment.isCandidate)
              .toList(growable: false);
          if (candidates.length > 1) {
            ambiguousSignals++;
            event = ReplayPortfolioStepEvent.multipleCandidatesSkipped;
          } else if (candidates.length == 1) {
            final candidate = candidates.single;
            if (candidate.direction == StrategyDirection.short &&
                !execution.supportsShort) {
              event = ReplayPortfolioStepEvent.unsupportedSignalSkipped;
            } else {
              pending = _PendingReplaySignal(
                assessment: candidate,
                signalAvailableAtUtc: decision.decisionTimeUtc,
                accountEquityQuote: equity,
              );
              event = ReplayPortfolioStepEvent.candidateCaptured;
            }
          }
        }
      }

      // Mark open positions to market. Realized P&L already includes the
      // allocated entry-fee share; subtract only the unallocated fee on the
      // still-open quantity. Exit costs for an unclosed position are not
      // invented here.
      var stepEquity = equity;
      final openTradeUpdate = tradeUpdate;
      if (openTradeUpdate != null &&
          openTradeUpdate.status == ReplayTradeStatus.open) {
        stepEquity = equity +
            openTradeUpdate.netRealizedPnlQuote +
            openTradeUpdate.unrealizedGrossPnlQuote -
            openTradeUpdate.unallocatedEntryFeesOnOpenQuantityQuote;
      }

      yield PointInTimeReplayPortfolioStep(
        index: index,
        decisionTimeUtc: decision.decisionTimeUtc,
        event: event,
        equityQuote: stepEquity,
        closedTradeCount: closedTrades,
        ambiguousSignalCount: ambiguousSignals,
        activeStrategy: pending?.assessment.strategy,
        activeInterval: pending?.assessment.interval,
        activeDirection: pending?.assessment.direction,
        tradeUpdate: tradeUpdate,
        completedTrade: completedTrade,
      );

      previousDecisionTime = decision.decisionTimeUtc;
      index++;
    }
  }

  void _verifyDecisionFrame(
    PointInTimeReplayDecision decision,
    PointInTimeReplayFrame frame,
  ) {
    if (decision.eligibleCandleCount != frame.candleCount) {
      throw StateError(
        'Replay decision and rebuilt frame have different candle counts.',
      );
    }
    for (final interval in MarketInterval.values) {
      final candles = frame.candlesFor(interval);
      if (decision.candleCounts[interval] != candles.length) {
        throw StateError(
          'Replay decision and frame disagree for \${interval.exchangeCode}.',
        );
      }
      final latestClose = candles.isEmpty ? null : candles.last.closeTimeMs;
      if (decision.latestClosedCandleCloseTimeMs[interval] != latestClose) {
        throw StateError(
          'Replay decision and frame disagree about the latest closed candle.',
        );
      }
    }
  }
}
