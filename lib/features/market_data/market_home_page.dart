import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/local/local_backup_service.dart';
import '../../data/local/sqlite_candle_store.dart';
import '../../data/local/storage_budget_guard.dart';
import '../../data/market_data/market_quote_repository.dart';
import '../../data/local/strategy_candidate_lifecycle_service.dart';
import '../../domain/market/candle.dart';
import '../../domain/market/candle_integrity_report.dart';
import '../../domain/market/candle_storage_snapshot.dart';
import '../../domain/market/device_storage_capacity.dart';
import '../../domain/market/market_data_source.dart';
import '../../domain/market/market_catalog.dart';
import 'market_directory_page.dart';
import '../../domain/market/baseline_strategy_engine.dart';
import '../../domain/market/market_feed_event.dart';
import '../../domain/market/market_interval.dart';
import '../../domain/market/technical_market_analysis.dart';
import '../../domain/market/technical_market_analyzer.dart';
import '../../domain/market/strategy_assessment.dart';

class MarketHomePage extends StatefulWidget {
  const MarketHomePage({
    required this.candleStore,
    required this.marketDataSource,
    required this.storageBudgetGuard,
    this.quoteRepository,
    super.key,
  });

  final SqliteCandleStore candleStore;
  final MarketDataSource marketDataSource;
  final StorageBudgetGuard storageBudgetGuard;
  final MarketQuoteRepository? quoteRepository;

  @override
  State<MarketHomePage> createState() => _MarketHomePageState();
}

class _MarketHomePageState extends State<MarketHomePage> {
  late final MarketDataSource _source;

  MarketInstrument get _instrument => _source.instrument;

  StreamSubscription<MarketFeedEvent>? _subscription;

  final Map<MarketInterval, Candle> _candles = {};
  final Map<MarketInterval, List<Candle>> _analysisHistory = {};
  late final TechnicalMarketAnalyzer _technicalAnalyzer;
  late final BaselineStrategyEngine _strategyEngine;
  late final StrategyCandidateLifecycleService _candidateLifecycleService;
  Future<void> _candidateProcessingQueue = Future<void>.value();
  int _activeResearchCandidateCount = 0;
  String? _candidateLifecycleError;
  String? _candidateLifecycleMessage;
  MultiTimeframeMarketAnalysis? _marketAnalysis;
  List<StrategyAssessment> _strategyAssessments = [];
  MarketConnectionStatus _connectionStatus =
      MarketConnectionStatus.disconnected;
  CandleIntegrityReport? _qualityReport;
  String? _connectionDetail;
  String? _storageError;
  CandleStorageSnapshot? _storageSnapshot;
  StorageBudget? _storageBudget;
  String? _capacityError;
  late final LocalBackupService _backupService;
  bool _backupBusy = false;
  String? _backupMessage;

  @override
  void initState() {
    super.initState();
    _source = widget.marketDataSource;
    _technicalAnalyzer = TechnicalMarketAnalyzer(
      readinessPolicy: TechnicalMarketAnalyzer.conservativeReadinessPolicy(),
    );
    _strategyEngine = BaselineStrategyEngine();
    _candidateLifecycleService = StrategyCandidateLifecycleService(
      store: widget.candleStore,
      // Provisional research-only timing assumptions; Reality Lab must validate them.
      policy: const StrategyCandidateLifecyclePolicy(
        candidateValidityIntervals: 3,
        maximumDataAgeIntervals: 2,
      ),
    );
    _backupService = LocalBackupService(
      candleStore: widget.candleStore,
      storageBudgetGuard: widget.storageBudgetGuard,
    );
    _subscription = _source.events.listen(_handleFeedEvent);
    unawaited(_loadStoredCandles());
    unawaited(_refreshActiveResearchCandidates());
    unawaited(_loadStorageSnapshot());
    unawaited(_source.start());
  }

  Future<void> _loadStoredCandles() async {
    for (final interval in MarketInterval.values) {
      try {
        final stored = await widget.candleStore.latestCandles(
          symbol: _instrument.symbol,
          instrumentId: _instrument.id,
          sourceId: _source.descriptor.id,
          interval: interval,
          limit: 300,
        );
        if (stored.isNotEmpty && mounted) {
          final ascending = stored.reversed.toList(growable: true);
          _analysisHistory[interval] = ascending;
          setState(() {
            final existing = _candles[interval];
            final cached = stored.first;
            if (existing == null ||
                cached.openTimeMs > existing.openTimeMs ||
                (cached.openTimeMs == existing.openTimeMs &&
                    cached.eventTimeMs > existing.eventTimeMs)) {
              _candles[interval] = cached;
            }
          });
        }
      } catch (error) {
        if (mounted) {
          setState(() => _storageError = error.toString());
        }
      }
    }
    _recalculateMarketAnalysis();
  }

  void _upsertAnalysisHistory(Candle candle) {
    final history = _analysisHistory.putIfAbsent(
      candle.interval,
      () => <Candle>[],
    );
    final index = history.indexWhere(
      (stored) => stored.openTimeMs == candle.openTimeMs,
    );
    if (index >= 0) {
      if (candle.eventTimeMs >= history[index].eventTimeMs) {
        history[index] = candle;
      }
    } else {
      history.add(candle);
    }
    history.sort((left, right) => left.openTimeMs.compareTo(right.openTimeMs));
    if (history.length > 300) {
      history.removeRange(0, history.length - 300);
    }
  }

  void _recalculateMarketAnalysis() {
    final offsetMs = _source.serverClockOffsetMs ?? 0;
    final nowUtc = DateTime.now().toUtc().add(
      Duration(milliseconds: offsetMs),
    );
    final result = _technicalAnalyzer.analyze(
      instrumentId: _instrument.id,
      sourceId: _source.descriptor.id,
      candlesByInterval: _analysisHistory,
      nowUtc: nowUtc,
      clockSynchronized: _source.isServerClockSynchronized,
    );
    final strategyAssessments = _strategyEngine.assessBoth(
      market: result,
      executionInterval: MarketInterval.oneHour,
    );
    if (mounted) {
      setState(() {
        _marketAnalysis = result;
        _strategyAssessments = strategyAssessments;
      });
    }
  }

  void _handleFeedEvent(MarketFeedEvent event) {
    if (!mounted) return;

    if (event is MarketStatusEvent) {
      setState(() {
        _connectionStatus = event.status;
        _connectionDetail = event.detail;
      });
      _recalculateMarketAnalysis();
      return;
    }

    if (event is MarketDataQualityEvent) {
      setState(() => _qualityReport = event.report);
      return;
    }

    if (event is MarketCandlesEvent) {
      var changed = false;
      for (final candle in event.candles) {
        final previous = _candles[candle.interval];
        final isNewer = previous == null ||
            candle.openTimeMs > previous.openTimeMs ||
            (candle.openTimeMs == previous.openTimeMs &&
                candle.eventTimeMs >= previous.eventTimeMs);
        _upsertAnalysisHistory(candle);
        if (isNewer) {
          _candles[candle.interval] = candle;
          changed = true;
        }
      }
      if (changed) setState(() {});
      if (event.candles.any((candle) => candle.isClosed)) {
        _recalculateMarketAnalysis();
        final executionCandles = event.candles
            .where(
              (candle) =>
                  candle.interval == MarketInterval.oneHour && candle.isClosed,
            )
            .toList(growable: false)
          ..sort((left, right) => left.closeTimeMs.compareTo(right.closeTimeMs));
        if (executionCandles.isNotEmpty) {
          _enqueueCandidateLifecycle(executionCandles.last);
        }
      }
      // REST history pages are persisted with their resume cursor before the
      // source emits this event. WebSocket candles use upsertAll separately.
      unawaited(_loadStorageSnapshot());
      return;
    }

    if (event is MarketCandleEvent) {
      final candle = event.candle;
      final previous = _candles[candle.interval];
      final isNewer = previous == null ||
          candle.openTimeMs > previous.openTimeMs ||
          (candle.openTimeMs == previous.openTimeMs &&
              candle.eventTimeMs >= previous.eventTimeMs);

      _upsertAnalysisHistory(candle);
      if (isNewer) {
        setState(() {
          _candles[candle.interval] = candle;
        });
      }
      if (candle.isClosed) {
        _recalculateMarketAnalysis();
        _enqueueCandidateLifecycle(candle);
      }
      unawaited(_persistCandles([candle]));
    }
  }

  void _enqueueCandidateLifecycle(Candle candle) {
    if (!candle.isClosed ||
        candle.interval != MarketInterval.oneHour ||
        !_source.isServerClockSynchronized ||
        _qualityReport == null ||
        !_qualityReport!.isClean) {
      return;
    }

    final assessments = List<StrategyAssessment>.of(_strategyAssessments);
    _candidateProcessingQueue = _candidateProcessingQueue.then((_) async {
      if (!mounted) return;
      try {
        final offsetMs = _source.serverClockOffsetMs ?? 0;
        final nowUtc = DateTime.now().toUtc().add(
          Duration(milliseconds: offsetMs),
        );
        final report = await _candidateLifecycleService.processClosedCandle(
          candle: candle,
          symbol: _instrument.symbol,
          instrumentId: _instrument.id,
          sourceId: _source.descriptor.id,
          assessments: assessments,
          nowUtc: nowUtc,
        );
        if (!mounted) return;
        setState(() {
          _activeResearchCandidateCount = report.activeCount;
          _candidateLifecycleError = null;
          _candidateLifecycleMessage =
              'تم تحديث سجل الفرص: ${report.createdCount} جديدة، '
              '${report.updatedCount} متابعة، ${report.finalizedCount} أُغلقت.';
        });
      } catch (error) {
        if (!mounted) return;
        setState(() => _candidateLifecycleError = error.toString());
      }
    });
  }

  Future<void> _refreshActiveResearchCandidates() async {
    try {
      final candidates =
          await widget.candleStore.loadActiveStrategyCandidates(
        instrumentId: _instrument.id,
        sourceId: _source.descriptor.id,
        interval: MarketInterval.oneHour,
      );
      if (!mounted) return;
      setState(() {
        _activeResearchCandidateCount = candidates.length;
        _candidateLifecycleError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _candidateLifecycleError = error.toString());
    }
  }

  Future<void> _loadStorageSnapshot() async {
    try {
      final budget = await widget.storageBudgetGuard.readBudget();
      final snapshot = await widget.candleStore.storageSnapshot(
        symbol: _instrument.symbol,
        instrumentId: _instrument.id,
        sourceId: _source.descriptor.id,
      );
      if (!mounted) return;
      setState(() {
        _storageSnapshot = snapshot;
        _storageBudget = budget;
        _capacityError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _capacityError = error.toString());
    }
  }

  Future<void> _persistCandles(Iterable<Candle> candles) async {
    final values = candles.toList(growable: false);
    if (values.isEmpty) return;
    try {
      const estimatedBytesPerCandle = 4 * 1024;
      if (!await widget.storageBudgetGuard.canGrowArchive(
        requiredBytes: values.length * estimatedBytesPerCandle,
      )) {
        if (mounted) {
          setState(
            () => _storageError =
                'توقف حفظ بيانات جديدة لحماية المساحة المتبقية. لم يتم حذف أي بيانات.',
          );
        }
        return;
      }
      await widget.candleStore.upsertAll(values);
      if (mounted && _storageError != null) {
        setState(() => _storageError = null);
        unawaited(_loadStorageSnapshot());
      }
    } catch (error) {
      if (mounted) {
        setState(() => _storageError = error.toString());
      }
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    unawaited(_source.dispose());
    super.dispose();
  }

  String get _connectionLabel {
    return switch (_connectionStatus) {
      MarketConnectionStatus.disconnected => 'غير متصل',
      MarketConnectionStatus.connecting => 'جارٍ الاتصال',
      MarketConnectionStatus.connected => 'متصل مباشر',
      MarketConnectionStatus.reconnecting => 'إعادة الاتصال',
    };
  }

  Color get _connectionColor {
    return switch (_connectionStatus) {
      MarketConnectionStatus.disconnected => const Color(0xFF8C98A5),
      MarketConnectionStatus.connecting => const Color(0xFFFFC66D),
      MarketConnectionStatus.connected => const Color(0xFF38C6A5),
      MarketConnectionStatus.reconnecting => const Color(0xFFFFA45B),
    };
  }

  String get _latencyLabel {
    final candle = _candles[MarketInterval.fifteenMinutes];
    if (!_source.isServerClockSynchronized) {
      return 'ساعة المصدر غير متزامنة؛ قياس التأخير غير موثوق';
    }
    if (candle == null || candle.transport != MarketDataTransport.webSocket) {
      return 'تأخير تقريبي: —';
    }
    return 'تأخير تقريبي: ${candle.estimatedLatencyMs} ms';
  }

  @override
  Widget build(BuildContext context) {
    final latest = _candles[MarketInterval.fifteenMinutes];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MarketDirectoryPage(
                                activeInstrumentId: _instrument.id,
                                activeSourceName: _source.descriptor.displayName,
                                quoteRepository: widget.quoteRepository,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.grid_view_rounded, size: 18),
                        label: const Text('قائمة الأسواق ومصادر الأسعار'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const SizedBox(height: 22),
                    _buildConnectionCard(),
                    if (_qualityReport != null) ...[
                      const SizedBox(height: 12),
                      _buildQualityCard(_qualityReport!),
                    ],
                    const SizedBox(height: 14),
                    _buildPriceCard(latest),
                    const SizedBox(height: 20),
                    _buildSectionTitle('التحليل الفني متعدد الأطر'),
                    const SizedBox(height: 10),
                    _buildMarketAnalysisCard(),
                    const SizedBox(height: 20),
                    _buildSectionTitle('الاستراتيجيات التجريبية'),
                    const SizedBox(height: 10),
                    _buildStrategyResearchCard(),
                    const SizedBox(height: 20),
                    _buildSectionTitle('الفواصل الزمنية'),
                    const SizedBox(height: 10),
                    ...MarketInterval.values.map(
                      (interval) => Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: _buildIntervalCard(interval, _candles[interval]),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildNoticeCard(),
                    const SizedBox(height: 12),
                    _buildStorageCard(),
                    const SizedBox(height: 12),
                    _buildBackupCard(),
                    if (_capacityError != null) ...[
                      const SizedBox(height: 8),
                      _buildErrorCard(
                        'تعذر قياس مساحة الهاتف',
                        _capacityError!,
                      ),
                    ],
                    if (_storageError != null) ...[
                      const SizedBox(height: 12),
                      _buildErrorCard(
                        'مشكلة في التخزين المحلي',
                        _storageError!,
                      ),
                    ],
                    if (_connectionDetail != null) ...[
                      const SizedBox(height: 12),
                      _buildErrorCard('تفاصيل الاتصال', _connectionDetail!),
                    ],
                    const SizedBox(height: 18),
                    const Center(
                      child: Text(
                        'ORBIT AI V2  •  تحليل فني أولي دون توصيات معتمدة',
                        style: TextStyle(
                          color: Color(0xFF687583),
                          fontSize: 11,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF173D3A),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.cyclone_rounded,
            color: Color(0xFF55D7B7),
            size: 29,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ORBIT AI',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'ذكاء السوق والتحليل',
                style: TextStyle(color: Color(0xFF8996A4), fontSize: 12),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF17232D),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFF273543)),
          ),
          child: const Text(
            'V2 • BETA',
            style: TextStyle(
              color: Color(0xFF9FB1C0),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: _connectionColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _connectionColor.withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'مصدر البيانات: ${_source.descriptor.displayName}',
                    style: const TextStyle(
                      color: Color(0xFFD5DEE6),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  _connectionLabel,
                  style: TextStyle(
                    color: _connectionColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _latencyLabel,
                style: const TextStyle(
                  color: Color(0xFF7F8D9C),
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityCard(CandleIntegrityReport report) {
    final warning = !report.isClean;
    final color = warning
        ? const Color(0xFFFFB36C)
        : const Color(0xFF55D7B7);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              warning ? Icons.warning_amber_rounded : Icons.verified_rounded,
              color: color,
              size: 21,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.summary,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'عدد الشموع المفحوصة: ${report.checkedCandles}',
                    style: const TextStyle(
                      color: Color(0xFF9AA7B4),
                      fontSize: 10,
                    ),
                  ),
                  ...report.issues.take(2).map(
                    (issue) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        issue.detail,
                        style: const TextStyle(
                          color: Color(0xFF9AA7B4),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceCard(Candle? candle) {
    final hasPrice = candle != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _instrument.displayName,
                    style: const TextStyle(
                      color: Color(0xFFAAB6C2),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  _instrument.typeLabel,
                  style: const TextStyle(
                    color: Color(0xFF6C7B89),
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              hasPrice ? '\$${_formatPrice(candle.close)}' : '—',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 35,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasPrice
                  ? 'آخر تحديث: ${_formatUtc(candle.receivedAtUtc)} UTC'
                  : 'بانتظار أول تحديث من السوق',
              style: const TextStyle(
                color: Color(0xFF82909E),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 18),
            const Divider(color: Color(0xFF27323E), height: 1),
            const SizedBox(height: 15),
            Row(
              children: [
                _priceMetric('الافتتاح', candle?.open),
                _priceMetric('الأعلى', candle?.high),
                _priceMetric('الأدنى', candle?.low),
                _priceMetric('الحجم', candle?.volume, isVolume: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceMetric(String label, double? value, {bool isVolume = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF748291), fontSize: 10),
          ),
          const SizedBox(height: 5),
          Text(
            value == null
                ? '—'
                : isVolume
                    ? value.toStringAsFixed(4)
                    : _formatPrice(value),
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: Color(0xFFD8E0E8),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );
  }

  Widget _buildIntervalCard(MarketInterval interval, Candle? candle) {
    final value = candle?.close;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF1A2732),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.candlestick_chart_rounded,
                color: Color(0xFF50CDB0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    interval.arabicLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    candle == null
                        ? 'بانتظار البيانات'
                        : candle.isClosed
                            ? 'شمعة مغلقة'
                            : 'شمعة قيد التكوين',
                    style: const TextStyle(
                      color: Color(0xFF7D8A98),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value == null ? '—' : '\$${_formatPrice(value)}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    if (_backupBusy) return;
    setState(() {
      _backupBusy = true;
      _backupMessage = null;
    });
    try {
      final fileName = await _backupService.exportBackupToUser(
        symbol: _instrument.symbol,
        instrumentId: _instrument.id,
        sourceId: _source.descriptor.id,
      );
      if (!mounted) return;
      setState(() {
        _backupMessage = fileName == null
            ? 'تم إلغاء حفظ النسخة الاحتياطية.'
            : 'تم حفظ النسخة الاحتياطية: $fileName';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _backupMessage = 'تعذر إنشاء النسخة: $error');
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    if (_backupBusy) return;
    setState(() {
      _backupBusy = true;
      _backupMessage = null;
    });
    try {
      final report = await _backupService.importBackupFromUser(
        expectedSymbol: _instrument.symbol,
        expectedInstrumentId: _instrument.id,
        expectedSourceId: _source.descriptor.id,
      );
      if (report == null) {
        if (mounted) {
          setState(() => _backupMessage = 'تم إلغاء اختيار النسخة الاحتياطية.');
        }
        return;
      }

      await _loadStoredCandles();
      await _loadStorageSnapshot();
      if (mounted) {
        setState(() {
          _backupMessage =
              'تم دمج ${report.candleRecords} شمعة و${report.cursorRecords} مؤشرات استئناف و${report.candidateRecords} فرصة و${report.candidateEventRecords} حدث. لم يتم حذف البيانات الحالية.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _backupMessage = 'تعذرت استعادة النسخة: $error');
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Widget _buildStorageCard() {
    final snapshot = _storageSnapshot;
    final budget = _storageBudget;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.storage_rounded,
                  color: Color(0xFF57CDB0),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'التخزين المحلي',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _storageMetric(
              'حجم ملفات SQLite الفعلي',
              snapshot == null
                  ? 'جارٍ القياس'
                  : _formatBytes(snapshot.physicalFileBytes),
            ),
            _storageMetric(
              'الشموع المحفوظة',
              snapshot == null ? '—' : snapshot.totalCandleCount.toString(),
            ),
            _storageMetric(
              'المساحة المتاحة في الهاتف',
              budget == null ? '—' : _formatBytes(budget.availableBytes),
            ),
            _storageMetric(
              'هامش الأمان المحمي',
              budget == null ? '—' : _formatBytes(budget.protectedReserveBytes),
            ),
            const Divider(color: Color(0xFF27323E), height: 18),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'المتاح للأرشيف بعد هامش الأمان',
                    style: TextStyle(
                      color: Color(0xFF9AA7B4),
                      fontSize: 10,
                    ),
                  ),
                ),
                Text(
                  budget == null
                      ? '—'
                      : _formatBytes(budget.availableForArchiveBytes),
                  style: TextStyle(
                    color: budget?.reserveReached == true
                        ? const Color(0xFFFFB36C)
                        : const Color(0xFF55D7B7),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            if (budget?.reserveReached == true) ...[
              const SizedBox(height: 6),
              const Text(
                'تم الوصول إلى هامش الأمان. يجب إيقاف توسعة الأرشيف حتى تتوفر مساحة إضافية.',
                style: TextStyle(
                  color: Color(0xFFFFB36C),
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 6),
            const Text(
              'الهامش الحالي مبدئي ويُعايَر بعد اختبار الجهاز الفعلي. لا يحذف التطبيق أي بيانات تلقائياً.',
              style: TextStyle(
                color: Color(0xFF748291),
                fontSize: 9,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackupCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.backup_rounded,
                  color: Color(0xFF57CDB0),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'النسخ الاحتياطي والاستعادة',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'احفظ تاريخ السوق ومؤشرات الاستئناف في ملف خارجي. الاستعادة تدمج البيانات ولا تمسح السجل الحالي.',
              style: TextStyle(
                color: Color(0xFF8B99A7),
                fontSize: 10,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _backupBusy ? null : _exportBackup,
                    icon: const Icon(Icons.save_alt_rounded, size: 17),
                    label: const Text('تصدير نسخة'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _backupBusy ? null : _restoreBackup,
                    icon: const Icon(
                      Icons.settings_backup_restore_rounded,
                      size: 17,
                    ),
                    label: const Text('استعادة نسخة'),
                  ),
                ),
              ],
            ),
            if (_backupBusy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 5),
              const Text(
                'جارٍ تجهيز ملف النسخة أو التحقق منه...',
                style: TextStyle(color: Color(0xFF8B99A7), fontSize: 10),
              ),
            ],
            if (_backupMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _backupMessage!,
                style: const TextStyle(
                  color: Color(0xFF9EDBCB),
                  fontSize: 10,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _storageMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF9AA7B4),
                fontSize: 10,
              ),
            ),
          ),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: Color(0xFFD5DEE6),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _formatBytes(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(unitIndex == 0 ? 0 : 1)} ${units[unitIndex]}';
  }

  Widget _buildMarketAnalysisCard() {
    final analysis = _marketAnalysis;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'حالة التحليل',
                    style: TextStyle(
                      color: Color(0xFFD8E0E8),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  analysis == null
                      ? 'قيد التهيئة'
                      : '${analysis.readyCount}/4 جاهز',
                  style: const TextStyle(
                    color: Color(0xFF55D7B7),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              analysis?.trendAlignmentLabel ??
                  'النتائج تصف حالة السوق فقط؛ لا تمثل احتمال ربح ولا توصية دخول.',
              style: const TextStyle(
                color: Color(0xFF82909E),
                fontSize: 10,
                height: 1.5,
              ),
            ),
            if (analysis == null) ...[
              const SizedBox(height: 12),
              const Text(
                'جارٍ تحميل السجل المغلق ومزامنة ساعة المصدر.',
                style: TextStyle(color: Color(0xFFB2BDC7), fontSize: 11),
              ),
            ] else ...[
              const SizedBox(height: 12),
              ...MarketInterval.values.map((interval) {
                final snapshot = analysis.intervals[interval];
                if (snapshot == null) {
                  return _buildWaitingAnalysis(interval, 'لم تُحسب نتيجة هذا الفاصل.');
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: snapshot.isReady
                      ? _buildReadyAnalysis(snapshot)
                      : _buildWaitingAnalysis(interval, snapshot.reason),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStrategyResearchCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'محرك الاستراتيجيات — وضع بحثي',
                    style: TextStyle(
                      color: Color(0xFFD8E0E8),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Text(
                  'غير منشور',
                  style: TextStyle(
                    color: Color(0xFFE1B96E),
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            const Text(
              'النتائج التالية مرشحات داخلية على إطار الساعة فقط. السعر المرجعي مأخوذ من آخر شمعة مغلقة، ولا يمثل سعر تنفيذ مضموناً. لا نحسب حجم مركز قبل إدخال رأس المال وافتراضات الرسوم والانزلاق الموثقة. لا توجد توصيات تداول معتمدة.',
              style: TextStyle(
                color: Color(0xFF8795A3),
                fontSize: 10,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  color: Color(0xFF55D7B7),
                  size: 14,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'فرص محفوظة وقيد المتابعة: $_activeResearchCandidateCount',
                    style: const TextStyle(
                      color: Color(0xFFA8B5C0),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (_candidateLifecycleMessage != null) ...[
              const SizedBox(height: 5),
              Text(
                _candidateLifecycleMessage!,
                style: const TextStyle(
                  color: Color(0xFF7F9A91),
                  fontSize: 9,
                ),
              ),
            ],
            if (_candidateLifecycleError != null) ...[
              const SizedBox(height: 5),
              Text(
                'تعذر تحديث سجل الفرص: $_candidateLifecycleError',
                style: const TextStyle(
                  color: Color(0xFFFFB36C),
                  fontSize: 9,
                ),
              ),
            ],
            if (_marketAnalysis == null) ...[
              const SizedBox(height: 12),
              const Text(
                'بانتظار اكتمال التحليل الفني متعدد الأطر.',
                style: TextStyle(color: Color(0xFFB2BDC7), fontSize: 11),
              ),
            ] else ...[
              const SizedBox(height: 12),
              ..._strategyAssessments.map(
                (assessment) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildStrategyAssessment(assessment),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStrategyAssessment(StrategyAssessment assessment) {
    final plan = assessment.pricePlan;
    final directionLabel = switch (assessment.direction) {
      StrategyDirection.long => 'ميل صاعد — مراقبة فقط',
      StrategyDirection.short => 'ميل هابط — مراقبة فقط',
      StrategyDirection.none => 'WAIT — انتظار الشروط',
    };
    final targetSummary = plan == null
        ? ''
        : plan.targets
            .map(
              (target) =>
                  '${target.multipleR.toStringAsFixed(0)}R: ${_formatPrice(target.price)}',
            )
            .join('  •  ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _strategyName(assessment.strategy),
                  style: const TextStyle(
                    color: Color(0xFFD8E0E8),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                assessment.isCandidate ? 'قيد المراقبة' : 'WAIT',
                style: TextStyle(
                  color: assessment.isCandidate
                      ? const Color(0xFFE1B96E)
                      : const Color(0xFF9AA7B3),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            directionLabel,
            style: const TextStyle(
              color: Color(0xFFB7C4CE),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            assessment.reason,
            style: const TextStyle(
              color: Color(0xFF8795A3),
              fontSize: 10,
              height: 1.45,
            ),
          ),
          if (plan != null) ...[
            const SizedBox(height: 8),
            _analysisMetric(
              'السعر المرجعي',
              _formatPrice(plan.referenceEntryPrice),
              'وقف بحثي',
              _formatPrice(plan.stopLoss),
            ),
            _analysisMetric(
              'المخاطرة',
              '${plan.riskDistanceAtr.toStringAsFixed(2)} ATR',
              'المسافة',
              _formatPrice(plan.riskDistance),
            ),
            const SizedBox(height: 3),
            Text(
              'أهداف إجمالية قبل الرسوم والانزلاق: $targetSummary',
              style: const TextStyle(
                color: Color(0xFFA8B5C0),
                fontSize: 9,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _strategyName(BaselineStrategyKind strategy) => switch (strategy) {
        BaselineStrategyKind.trendFollowing => 'Trend Following • اتباع الاتجاه',
        BaselineStrategyKind.meanReversion => 'Mean Reversion • العودة للمتوسط',
      };

  Widget _buildWaitingAnalysis(MarketInterval interval, String reason) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${interval.exchangeCode.toUpperCase()} • ${interval.arabicLabel}',
            style: const TextStyle(
              color: Color(0xFFB6C2CC),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            reason,
            style: const TextStyle(
              color: Color(0xFF8795A3),
              fontSize: 10,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadyAnalysis(IntervalTechnicalAnalysis snapshot) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF151E28),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${snapshot.interval.exchangeCode.toUpperCase()} • ${snapshot.interval.arabicLabel}',
                  style: const TextStyle(
                    color: Color(0xFFD8E0E8),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _regimeLabel(snapshot.regime!),
                style: const TextStyle(
                  color: Color(0xFF55D7B7),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _analysisMetric(
            'الزخم',
            _momentumLabel(snapshot.momentum!),
            'التذبذب',
            _volatilityLabel(snapshot.volatility!),
          ),
          _analysisMetric(
            'RSI 14',
            snapshot.rsi14!.toStringAsFixed(1),
            'ATR %',
            snapshot.atrPercent!.toStringAsFixed(3),
          ),
          _analysisMetric(
            'البنية',
            _structureLabel(snapshot.structureBias!),
            'الحدث',
            _structureEventLabel(snapshot.structureEvent),
          ),
          _analysisMetric(
            'EMA 20',
            _formatPrice(snapshot.ema20!),
            'EMA 50',
            _formatPrice(snapshot.ema50!),
          ),
          _analysisMetric(
            'EMA 200',
            _formatPrice(snapshot.ema200!),
            'السيولة',
            _liquiditySweepLabel(snapshot.liquiditySweep),
          ),
          _analysisMetric(
            'MACD H',
            snapshot.macdHistogram!.toStringAsFixed(2),
            'الحجم',
            snapshot.volumeAboveAverage ? 'فوق متوسط 20' : 'ليس أعلى من المتوسط',
          ),
          if (snapshot.nearestSupport != null ||
              snapshot.nearestResistance != null) ...[
            const SizedBox(height: 4),
            _analysisMetric(
              'دعم قريب',
              snapshot.nearestSupport == null
                  ? '—'
                  : '${_formatPrice(snapshot.nearestSupport!.level)} '
                      '(${snapshot.nearestSupport!.confirmedTouches} لمسات)',
              'مقاومة قريبة',
              snapshot.nearestResistance == null
                  ? '—'
                  : '${_formatPrice(snapshot.nearestResistance!.level)} '
                      '(${snapshot.nearestResistance!.confirmedTouches} لمسات)',
            ),
          ],
          if (snapshot.lastSwingHigh != null ||
              snapshot.lastSwingLow != null) ...[
            const SizedBox(height: 5),
            Text(
              'آخر قمة مؤكدة: ${snapshot.lastSwingHigh == null ? '—' : _formatPrice(snapshot.lastSwingHigh!)}'
              '   •   آخر قاع مؤكد: ${snapshot.lastSwingLow == null ? '—' : _formatPrice(snapshot.lastSwingLow!)}',
              style: const TextStyle(
                color: Color(0xFF8795A3),
                fontSize: 9,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _analysisMetric(
    String firstLabel,
    String firstValue,
    String secondLabel,
    String secondValue,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$firstLabel: $firstValue',
              style: const TextStyle(
                color: Color(0xFFA8B5C0),
                fontSize: 10,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '$secondLabel: $secondValue',
              textAlign: TextAlign.left,
              style: const TextStyle(
                color: Color(0xFFA8B5C0),
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _regimeLabel(MarketRegime regime) => switch (regime) {
        MarketRegime.bullishTrend => 'اتجاه صاعد',
        MarketRegime.bearishTrend => 'اتجاه هابط',
        MarketRegime.range => 'تماسك / نطاق',
        MarketRegime.transition => 'مرحلة انتقالية',
      };

  String _volatilityLabel(MarketVolatilityRegime value) => switch (value) {
        MarketVolatilityRegime.low => 'منخفض',
        MarketVolatilityRegime.normal => 'طبيعي',
        MarketVolatilityRegime.high => 'مرتفع',
      };

  String _momentumLabel(MarketMomentum value) => switch (value) {
        MarketMomentum.bullish => 'إيجابي',
        MarketMomentum.bearish => 'سلبي',
        MarketMomentum.neutral => 'محايد',
      };

  String _structureLabel(MarketStructureBias value) => switch (value) {
        MarketStructureBias.bullish => 'قمم وقيعان صاعدة',
        MarketStructureBias.bearish => 'قمم وقيعان هابطة',
        MarketStructureBias.neutral => 'غير محسوم',
      };

  String _structureEventLabel(MarketStructureEvent value) => switch (value) {
        MarketStructureEvent.bullishBreakOfStructure => 'BOS صاعد',
        MarketStructureEvent.bearishBreakOfStructure => 'BOS هابط',
        MarketStructureEvent.bullishChangeOfCharacter => 'CHOCH صاعد',
        MarketStructureEvent.bearishChangeOfCharacter => 'CHOCH هابط',
        MarketStructureEvent.none => 'لا يوجد كسر',
      };

  String _liquiditySweepLabel(LiquiditySweep value) => switch (value) {
        LiquiditySweep.buySide => 'سحب سيولة الشراء',
        LiquiditySweep.sellSide => 'سحب سيولة البيع',
        LiquiditySweep.none => 'لا توجد إشارة مؤكدة',
      };

  Widget _buildNoticeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF63BDA8),
              size: 21,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تحليل فني أولي — دون توصيات معتمدة',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'يعرض التطبيق الآن الاتجاه والزخم والتذبذب والبنية السوقية والسيولة على الفواصل الأربعة. '
                    'إشارات التداول ستبقى معطلة حتى اكتمال الاختبار التاريخي ومعايرة الاستراتيجية. '
                    'ترخيص إعادة عرض بيانات Binance لم يُحسم بعد؛ لا تعتمد هذه النسخة للنشر العام أو الاستخدام التجاري.',
                    style: TextStyle(
                      color: Color(0xFF9AA7B4),
                      height: 1.55,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(String title, String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFFFB48F),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              style: const TextStyle(color: Color(0xFFB1BBC5), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double value) {
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final digits = parts.first;
    final grouped = StringBuffer();

    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(digits[index]);
    }

    return '${grouped.toString()}.${parts.last}';
  }

  String _formatUtc(DateTime value) {
    final date = value.toUtc();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}
