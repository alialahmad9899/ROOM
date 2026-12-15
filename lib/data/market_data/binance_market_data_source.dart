import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../domain/market/candle.dart';
import '../../domain/market/candle_integrity_analyzer.dart';
import '../../domain/market/candle_integrity_report.dart';
import '../../domain/market/candle_sequence_tracker.dart';
import '../../domain/market/market_data_source.dart';
import '../../domain/market/market_feed_event.dart';
import '../../domain/market/historical_archive_source.dart';
import '../../domain/market/market_catalog.dart';
import '../../domain/market/market_interval.dart';

typedef HistoricalPagePersister = Future<void> Function(
  Iterable<Candle> candles, {
  required int nextOpenTimeMs,
});

typedef ArchiveGrowthCheck = Future<bool> Function({
  required bool forceRefresh,
  required int requiredBytes,
});

class _MarketDataHttpException implements Exception {
  const _MarketDataHttpException({
    required this.statusCode,
    this.retryAfter,
  });

  final int statusCode;
  final Duration? retryAfter;

  @override
  String toString() => 'Market data HTTP $statusCode.';
}

Duration? _parseRetryAfter(String? headerValue) {
  final value = headerValue?.trim();
  if (value == null || value.isEmpty) return null;

  final seconds = int.tryParse(value);
  if (seconds != null) {
    return _boundedRetryAfter(Duration(seconds: seconds));
  }

  try {
    final retryAt = HttpDate.parse(value);
    return _boundedRetryAfter(retryAt.difference(DateTime.now().toUtc()));
  } on FormatException {
    return null;
  }
}

Duration _boundedRetryAfter(Duration delay) {
  if (delay < const Duration(seconds: 1)) {
    return const Duration(seconds: 1);
  }
  if (delay > const Duration(hours: 24)) {
    return const Duration(hours: 24);
  }
  return delay;
}

// Conservative SQLite/index allowance per candle. The storage guard checks
// the complete upcoming write against the remaining space above system reserve.
const int _estimatedBytesPerCandle = 4 * 1024;

/// Public market-data-only adapter. It never authenticates or submits orders.
class BinanceMarketDataSource implements MarketDataSource, HistoricalArchiveSource {
  BinanceMarketDataSource({
    this.instrument = MarketCatalog.btcUsdtSpot,
    this.descriptor = MarketCatalog.binancePublicSpot,
    this.symbol = 'BTCUSDT',
    List<MarketInterval>? intervals,
    Map<MarketInterval, int>? resumeFromOpenTimeMs,
    this.persistHistoricalPage,
    this.restHost = 'data-api.binance.vision',
    this.restScheme = 'https',
    this.restPort = 443,
    this.webSocketHost = 'data-stream.binance.vision',
    this.webSocketScheme = 'wss',
    this.webSocketPort = 443,
    this.backfillRetryBaseDelay = const Duration(seconds: 5),
    this.backfillRetryMaxDelay = const Duration(minutes: 5),
    this.connectionRotationDelay = const Duration(hours: 23, minutes: 45),
    this.maxHistoricalPagesPerInterval = 10,
    this.canGrowArchive,
  })  : intervals = intervals ?? MarketInterval.values,
        _resumeFromOpenTimeMs = Map<MarketInterval, int>.of(
          resumeFromOpenTimeMs ?? const {},
        ),
        _events = StreamController<MarketFeedEvent>.broadcast() {
    _sequenceTracker = CandleSequenceTracker(
      initialPositions: _resumeFromOpenTimeMs,
    );
    instrument.validate();
    descriptor.validate();
    if (!descriptor.supports(MarketDataCapability.restHistory) ||
        !descriptor.supports(MarketDataCapability.liveCandles) ||
        !descriptor.supports(MarketDataCapability.serverClock)) {
      throw ArgumentError(
        'The selected source does not support the required market-data capabilities.',
      );
    }
    if (symbol.isEmpty || symbol != instrument.symbol) {
      throw ArgumentError.value(
        symbol,
        'symbol',
        'Must match the selected instrument symbol.',
      );
    }
    if (this.intervals.isEmpty) {
      throw ArgumentError.value(intervals, 'intervals', 'Cannot be empty.');
    }
    if (restHost.isEmpty ||
        webSocketHost.isEmpty ||
        restPort < 1 ||
        restPort > 65535 ||
        webSocketPort < 1 ||
        webSocketPort > 65535) {
      throw ArgumentError('Invalid market-data endpoint configuration.');
    }
    if (maxHistoricalPagesPerInterval < 1 ||
        maxHistoricalPagesPerInterval > 10) {
      throw ArgumentError.value(
        maxHistoricalPagesPerInterval,
        'maxHistoricalPagesPerInterval',
        'Must be between 1 and 10.',
      );
    }
    if (connectionRotationDelay.inMilliseconds < 1 ||
        connectionRotationDelay >= const Duration(hours: 24)) {
      throw ArgumentError.value(
        connectionRotationDelay,
        'connectionRotationDelay',
        'Must be positive and shorter than 24 hours.',
      );
    }
    if (backfillRetryBaseDelay.inMilliseconds < 1 ||
        backfillRetryMaxDelay.inMilliseconds <
            backfillRetryBaseDelay.inMilliseconds) {
      throw ArgumentError('Invalid historical backfill retry delays.');
    }
  }

  @override
  final MarketInstrument instrument;

  @override
  final MarketSourceDescriptor descriptor;

  final String symbol;
  final List<MarketInterval> intervals;
  final String restHost;
  final String restScheme;
  final int restPort;
  final String webSocketHost;
  final String webSocketScheme;
  final int webSocketPort;
  final Duration backfillRetryBaseDelay;
  final Duration backfillRetryMaxDelay;
  final Duration connectionRotationDelay;
  final int maxHistoricalPagesPerInterval;

  // Only completed REST page persistence can advance this cursor.
  final Map<MarketInterval, int> _resumeFromOpenTimeMs;
  final HistoricalPagePersister? persistHistoricalPage;
  final ArchiveGrowthCheck? canGrowArchive;

  final StreamController<MarketFeedEvent> _events;
  final HttpClient _httpClient = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);
  final CandleIntegrityAnalyzer _integrityAnalyzer =
      const CandleIntegrityAnalyzer();
  late final CandleSequenceTracker _sequenceTracker;

  WebSocketChannel? _channel;
  // This subscription is cancelled on stop(), reconnect, or disposal.
  // ignore: cancel_subscriptions
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _reconnectTimer;
  Timer? _connectionRotationTimer;
  Timer? _backfillContinuationTimer;
  Timer? _backfillRetryTimer;

  bool _started = false;
  bool _backfillRunning = false;
  bool _archiveBackfillRunning = false;
  bool _initialBackfillCompleted = false;
  int _pendingBackfillLimit = 0;
  int _backfillRetryAttempt = 0;
  int _retryAttempt = 0;
  int _serverClockOffsetMs = 0;
  bool _serverClockSynchronized = false;
  MarketConnectionStatus _lastStatus =
      MarketConnectionStatus.disconnected;

  @override
  bool get isServerClockSynchronized => _serverClockSynchronized;

  @override
  int? get serverClockOffsetMs =>
      _serverClockSynchronized ? _serverClockOffsetMs : null;

  @override
  Stream<MarketFeedEvent> get events => _events.stream;

  @override
  Future<void> start() async {
    if (_started) return;

    _started = true;
    _backfillRetryAttempt = 0;
    _emitStatus(
      MarketConnectionStatus.connecting,
      detail: 'مزامنة ساعة مصدر البيانات...',
    );
    final initialClockSyncFailure = await _synchronizeServerClock();
    final initialClockFailureIsRateLimit =
        initialClockSyncFailure != null &&
            (initialClockSyncFailure.statusCode == HttpStatus.tooManyRequests ||
                initialClockSyncFailure.statusCode == 418 ||
                initialClockSyncFailure.retryAfter != null);
    await _connect();
    unawaited(
      _backfillHistory(
        limit: 1000,
        synchronizeClock:
            !initialClockFailureIsRateLimit && !_serverClockSynchronized,
        clockSyncFailure: initialClockFailureIsRateLimit
            ? initialClockSyncFailure
            : null,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _started = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectionRotationTimer?.cancel();
    _connectionRotationTimer = null;
    _backfillContinuationTimer?.cancel();
    _backfillContinuationTimer = null;
    _backfillRetryTimer?.cancel();
    _backfillRetryTimer = null;
    _backfillRetryAttempt = 0;

    final subscription = _socketSubscription;
    _socketSubscription = null;
    await subscription?.cancel();

    final channel = _channel;
    _channel = null;
    await channel?.sink.close();

    _emitStatus(MarketConnectionStatus.disconnected);
  }

  @override
  Future<void> dispose() async {
    await stop();
    _httpClient.close(force: true);
    await _events.close();
  }

  Uri _buildStreamUri() {
    final streams = intervals
        .map(
          (interval) =>
              '${symbol.toLowerCase()}@kline_${interval.exchangeCode}',
        )
        .join('/');

    return Uri(
      scheme: webSocketScheme,
      host: webSocketHost,
      port: webSocketPort,
      path: '/stream',
      queryParameters: {'streams': streams},
    );
  }

  Uri _buildRestUri(String path, [Map<String, String>? query]) {
    return Uri(
      scheme: restScheme,
      host: restHost,
      port: restPort,
      path: path,
      queryParameters: query,
    );
  }

  Future<void> _connect() async {
    if (!_started) return;

    _emitStatus(MarketConnectionStatus.connecting);
    try {
      final channel = WebSocketChannel.connect(_buildStreamUri());
      _channel = channel;
      await channel.ready.timeout(const Duration(seconds: 15));

      if (!_started) {
        await channel.sink.close();
        return;
      }

      _emitStatus(MarketConnectionStatus.connected);
      _connectionRotationTimer?.cancel();
      _connectionRotationTimer = Timer(
        connectionRotationDelay,
        () => _scheduleReconnect(
          'تجديد استباقي لاتصال السوق قبل حد 24 ساعة.',
        ),
      );
      _socketSubscription = channel.stream.listen(
        _handleMessage,
        onError: (Object error, StackTrace stackTrace) {
          _scheduleReconnect('انقطع اتصال السوق: $error');
        },
        onDone: () {
          _scheduleReconnect('أُغلق اتصال مصدر البيانات.');
        },
        cancelOnError: true,
      );

      if (_initialBackfillCompleted || _backfillRunning) {
        // A reconnect can happen while the startup history request is still
        // running. Queue another reconciliation instead of silently skipping
        // the recovery pass.
        unawaited(_backfillHistory(limit: 1000));
      }
    } catch (error) {
      _scheduleReconnect('تعذر الاتصال بمصدر البيانات: $error');
    }
  }

  void _handleMessage(dynamic rawMessage) {
    if (rawMessage is! String) return;

    try {
      final decoded = jsonDecode(rawMessage);
      if (decoded is! Map<String, dynamic>) return;

      final candle = Candle.fromBinanceEnvelope(
        decoded,
        sourceClockOffsetMs: _serverClockOffsetMs,
        instrumentId: instrument.id,
        transport: MarketDataTransport.webSocket,
        sourceId: descriptor.id,
      );
      final report = _integrityAnalyzer.analyze(
        [candle],
        sourceClockSynchronized: _serverClockSynchronized,
      );

      // Stale live updates are quarantined. A later REST backfill can recover
      // the candle without presenting old data as a current market update.
      if (report.staleLiveEventCount > 0 || report.invalidCount > 0) {
        _emitQuality(report);
        return;
      }

      final sequence = _sequenceTracker.observe(candle);
      if (sequence.state == CandleSequenceState.outOfOrder) {
        _emitStatus(
          _lastStatus,
          detail:
              'وصل تحديث قديم خارج ترتيب شموع ${candle.interval.exchangeCode}؛ تم استبعاده وستتم إعادة مزامنة التاريخ.',
        );
        unawaited(_backfillHistory(limit: 1000));
        return;
      }
      if (sequence.state == CandleSequenceState.gap) {
        final missing = sequence.missingCandles;
        final detail = missing > 0
            ? 'رُصدت فجوة في شموع ${candle.interval.exchangeCode} (نحو $missing شمعة)؛ جارٍ استرداد التاريخ.'
            : 'رُصد خلل في تسلسل شموع ${candle.interval.exchangeCode}؛ جارٍ استرداد التاريخ.';
        _emitStatus(_lastStatus, detail: detail);
        unawaited(_backfillHistory(limit: 1000));
      }

      _retryAttempt = 0;
      _emitCandle(candle);
    } on FormatException {
      // Unsupported or malformed payloads are not promoted to market data.
    } catch (error) {
      _emitStatus(
        _lastStatus,
        detail: 'تعذر معالجة تحديث سوق: $error',
      );
    }
  }

  Future<_MarketDataHttpException?> _synchronizeServerClock() async {
    try {
      final requestStartedAt =
          DateTime.now().toUtc().millisecondsSinceEpoch;
      final payload = await _getJson(
        _buildRestUri('/api/v3/time'),
      );
      final receivedAt =
          DateTime.now().toUtc().millisecondsSinceEpoch;

      if (payload is! Map<String, dynamic> ||
          payload['serverTime'] is! num) {
        throw const FormatException('Invalid server-time response.');
      }

      final midpoint = (requestStartedAt + receivedAt) ~/ 2;
      _serverClockOffsetMs = (payload['serverTime'] as num).toInt() - midpoint;
      _serverClockSynchronized = true;
      _emitStatus(_lastStatus);
      return null;
    } catch (error) {
      // Continue with zero offset, but expose that clock sync failed.
      _serverClockOffsetMs = 0;
      _serverClockSynchronized = false;
      _emitStatus(
        _lastStatus,
        detail: 'تعذرت مزامنة ساعة المصدر؛ قياس التأخير غير متاح: $error',
      );
      return error is _MarketDataHttpException ? error : null;
    }
  }

  Future<void> _backfillHistory({
    required int limit,
    bool synchronizeClock = true,
    _MarketDataHttpException? clockSyncFailure,
  }) async {
    if (!_started) return;
    if (_backfillRunning || _backfillRetryTimer != null) {
      // A reconnect, gap or out-of-order event must not bypass a provider's
      // Retry-After delay. Keep the largest requested backfill and let the
      // existing retry timer resume it when the delay expires.
      if (limit > _pendingBackfillLimit) {
        _pendingBackfillLimit = limit;
      }
      return;
    }
    _backfillContinuationTimer?.cancel();
    _backfillContinuationTimer = null;
    _backfillRunning = true;
    var hadFailure = false;
    Duration? serverRetryAfter;

    try {
      final clockFailure = clockSyncFailure ??
          (synchronizeClock ? await _synchronizeServerClock() : null);
      if (clockFailure != null &&
          (clockFailure.statusCode == HttpStatus.tooManyRequests ||
              clockFailure.statusCode == 418 ||
              clockFailure.retryAfter != null)) {
        hadFailure = true;
        serverRetryAfter = clockFailure.retryAfter;
        _emitStatus(
          _lastStatus,
          detail:
              'تأجل استرداد التاريخ لاحترام مهلة مصدر البيانات قبل متابعة الشموع.',
        );
        return;
      }

      for (final interval in intervals) {
        if (!_started) break;

        // First install: seed the recent window. Later runs resume from the
        // last atomically persisted REST page for this exact interval.
        var resumeCursor = _resumeFromOpenTimeMs[interval];
        final isResuming = resumeCursor != null;
        final maxPagesPerInterval = maxHistoricalPagesPerInterval;

        try {
          for (var pageIndex = 0;
              pageIndex < (isResuming ? maxPagesPerInterval : 1);
              pageIndex++) {
            if (!_started) break;

            if (!await _canGrowArchive(
              requiredBytes: limit * _estimatedBytesPerCandle,
            )) {
              _emitStatus(
                _lastStatus,
                detail:
                    'توقفت مزامنة التاريخ لحماية مساحة الهاتف المتبقية. ستتم إعادة فحص المساحة تلقائياً.',
              );
              _scheduleStorageRetry(limit);
              return;
            }

            final previousCursor = resumeCursor;
            final query = <String, String>{
              'symbol': symbol,
              'interval': interval.exchangeCode,
              'limit': '$limit',
            };
            if (resumeCursor != null) {
              // Include the previous page's last candle to refresh a candle
              // that may have been open when the app was last stopped.
              query['startTime'] = '$resumeCursor';
            }

            final payload = await _getJson(
              _buildRestUri('/api/v3/klines', query),
            );
            if (payload is! List) {
              throw const FormatException('Invalid kline history response.');
            }

            final receivedAt = DateTime.now().toUtc();
            final candles = <Candle>[];
            for (final row in payload) {
              if (!_started) break;
              if (row is! List) continue;
              candles.add(
                Candle.fromBinanceRestRow(
                  row,
                  symbol: symbol,
                  interval: interval,
                  receivedAt: receivedAt,
                  sourceClockOffsetMs: _serverClockOffsetMs,
                  instrumentId: instrument.id,
                  transport: MarketDataTransport.rest,
                  sourceId: descriptor.id,
                ),
              );
            }

            if (!_started || candles.isEmpty) break;

            final report = _integrityAnalyzer.analyze(candles);
            _emitQuality(report);

            final nextCursor = candles.last.openTimeMs;
            // Store the page and its cursor before publishing or advancing to
            // another page. A failed write must never skip historical data.
            final persistPage = persistHistoricalPage;
            if (persistPage != null) {
              if (!await _canGrowArchive(
                forceRefresh: true,
                requiredBytes: candles.length * _estimatedBytesPerCandle,
              )) {
                _emitStatus(
                  _lastStatus,
                  detail:
                      'توقفت مزامنة التاريخ لحماية مساحة الهاتف المتبقية. لم يتم تحريك مؤشر الاستئناف.',
                );
                _scheduleStorageRetry(limit);
                return;
              }
              await persistPage(candles, nextOpenTimeMs: nextCursor);
            }
            resumeCursor = nextCursor;
            _resumeFromOpenTimeMs[interval] = nextCursor;
            _sequenceTracker.seed(interval, nextCursor);
            _emitCandles(candles);

            if (!isResuming || candles.length < limit) break;

            if (previousCursor != null && nextCursor <= previousCursor) {
              _emitStatus(
                _lastStatus,
                detail:
                    'توقفت مزامنة ${interval.exchangeCode} لأن موضع الاستئناف لم يتقدم.',
              );
              break;
            }

            if (pageIndex == maxPagesPerInterval - 1) {
              _pendingBackfillLimit = limit;
              _emitStatus(
                _lastStatus,
                detail:
                    'استرداد ${interval.exchangeCode} وصل إلى حد الصفحات لهذه الجولة؛ ستكمل المزامنة تلقائياً بعد استراحة قصيرة.',
              );
            }
          }
        } catch (error) {
          hadFailure = true;
          _emitStatus(
            _lastStatus,
            detail: 'تعذر استرجاع شموع ${interval.exchangeCode}: $error',
          );
          if (error is _MarketDataHttpException) {
            final retryAfter = error.retryAfter;
            if (retryAfter != null &&
                (serverRetryAfter == null || retryAfter > serverRetryAfter)) {
              serverRetryAfter = retryAfter;
            }
            if (error.statusCode == HttpStatus.tooManyRequests ||
                error.statusCode == 418 ||
                retryAfter != null) {
              // Stop requesting other intervals while the provider is
              // rate-limiting this client or has supplied an explicit delay.
              break;
            }
          }
        }
      }

      _initialBackfillCompleted = true;
    } finally {
      _backfillRunning = false;
      final pendingLimit = _pendingBackfillLimit;
      _pendingBackfillLimit = 0;
      if (_started && hadFailure && _backfillContinuationTimer == null) {
        // A server-specified Retry-After must take precedence over the short
        // page-continuation delay. Preserve the pending continuation so it is
        // resumed after the failed request has been retried successfully.
        _pendingBackfillLimit = pendingLimit;
        _scheduleBackfillRetry(retryAfter: serverRetryAfter);
      } else if (
        _started &&
        pendingLimit > 0 &&
        _backfillContinuationTimer == null
      ) {
        _backfillContinuationTimer = Timer(
          const Duration(seconds: 2),
          () {
            _backfillContinuationTimer = null;
            if (_started) {
              unawaited(_backfillHistory(limit: pendingLimit));
            }
          },
        );
      } else if (_started && !hadFailure) {
        _backfillRetryAttempt = 0;
      }
    }
  }

  void _scheduleBackfillRetry({Duration? retryAfter}) {
    if (!_started || _backfillRetryTimer != null) return;

    final exponent = _backfillRetryAttempt > 6 ? 6 : _backfillRetryAttempt;
    final multiplier = 1 << exponent;
    final requestedDelayMs =
        backfillRetryBaseDelay.inMilliseconds * multiplier;
    final exponentialDelayMs =
        requestedDelayMs > backfillRetryMaxDelay.inMilliseconds
            ? backfillRetryMaxDelay.inMilliseconds
            : requestedDelayMs;
    final delayMs = retryAfter == null
        ? exponentialDelayMs
        : retryAfter.inMilliseconds;
    _backfillRetryAttempt++;

    _emitStatus(
      _lastStatus,
      detail:
          'تعذر استكمال التاريخ مؤقتاً؛ ستتم إعادة المحاولة تلقائياً بعد $delayMs ms.',
    );
    _backfillRetryTimer = Timer(
      Duration(milliseconds: delayMs),
      () {
        _backfillRetryTimer = null;
        if (_started) {
          unawaited(_backfillHistory(limit: 1000));
        }
      },
    );
  }

  Future<bool> _canGrowArchive({
    bool forceRefresh = false,
    int requiredBytes = 0,
  }) async {
    final check = canGrowArchive;
    if (check == null) return true;
    try {
      return await check(
        forceRefresh: forceRefresh,
        requiredBytes: requiredBytes,
      );
    } catch (_) {
      return false;
    }
  }

  void _scheduleStorageRetry(int limit) {
    if (!_started) return;
    _backfillContinuationTimer?.cancel();
    _backfillContinuationTimer = Timer(
      const Duration(seconds: 35),
      () async {
        _backfillContinuationTimer = null;
        if (!_started) return;

        final canGrow = await _canGrowArchive(
          forceRefresh: true,
          requiredBytes: limit * _estimatedBytesPerCandle,
        );
        if (canGrow) {
          unawaited(_backfillHistory(limit: limit));
        } else {
          _scheduleStorageRetry(limit);
        }
      },
    );
  }

  /// Downloads older closed candles without moving the live resume cursor.
  /// Each call is bounded to at most ten REST pages.
  @override
  Future<HistoricalArchiveBackfillResult> fetchOlderCandles({
    required MarketInterval interval,
    required int beforeOpenTimeMs,
    int pageSize = 1000,
    int maxPages = 10,
  }) async {
    if (!_started) {
      throw StateError('Start the market source before archive backfill.');
    }
    if (!intervals.contains(interval)) {
      throw ArgumentError.value(interval, 'interval', 'Not enabled by this source.');
    }
    if (beforeOpenTimeMs <= 0 ||
        pageSize < 1 ||
        pageSize > 1000 ||
        maxPages < 1 ||
        maxPages > 10) {
      throw ArgumentError('Historical archive page configuration is invalid.');
    }
    if (persistHistoricalPage == null) {
      throw StateError('Historical archive persistence is not configured.');
    }
    if (_archiveBackfillRunning || _backfillRunning) {
      throw StateError('Another market history operation is already running.');
    }

    if (!_serverClockSynchronized) {
      final syncFailure = await _synchronizeServerClock();
      if (syncFailure != null || !_serverClockSynchronized) {
        throw StateError('Source clock must be synchronized before archive backfill.');
      }
    }

    _archiveBackfillRunning = true;
    var pagesDownloaded = 0;
    var candlesDownloaded = 0;
    var earliestOpenTimeMs = beforeOpenTimeMs;
    var reachedBeginning = false;
    var stoppedForStorage = false;
    var cursor = beforeOpenTimeMs - 1;

    try {
      for (var pageIndex = 0; pageIndex < maxPages; pageIndex++) {
        if (!_started) break;
        if (!await _canGrowArchive(
          forceRefresh: true,
          requiredBytes: pageSize * _estimatedBytesPerCandle,
        )) {
          stoppedForStorage = true;
          break;
        }

        final payload = await _getJson(
          _buildRestUri('/api/v3/klines', {
            'symbol': symbol,
            'interval': interval.exchangeCode,
            'endTime': '$cursor',
            'limit': '$pageSize',
          }),
        );
        if (payload is! List) {
          throw const FormatException('Invalid older-history response.');
        }

        final receivedAt = DateTime.now().toUtc();
        final candles = <Candle>[];
        for (final row in payload) {
          if (row is! List) {
            throw const FormatException('Older-history page contains an invalid row.');
          }
          final candle = Candle.fromBinanceRestRow(
            row,
            symbol: symbol,
            interval: interval,
            receivedAt: receivedAt,
            sourceClockOffsetMs: _serverClockOffsetMs,
            instrumentId: instrument.id,
            transport: MarketDataTransport.rest,
            sourceId: descriptor.id,
          );
          if (candle.isClosed) candles.add(candle);
        }
        candles.sort((left, right) => left.openTimeMs.compareTo(right.openTimeMs));
        if (candles.isEmpty) {
          reachedBeginning = true;
          break;
        }

        final report = _integrityAnalyzer.analyze(candles);
        if (!report.isClean || report.checkedCandles != candles.length) {
          throw StateError('Older-history page failed the candle integrity check.');
        }
        if (!await _canGrowArchive(
          forceRefresh: true,
          requiredBytes: candles.length * _estimatedBytesPerCandle,
        )) {
          stoppedForStorage = true;
          break;
        }

        final pageEarliest = candles.first.openTimeMs;
        await persistHistoricalPage!(
          candles,
          nextOpenTimeMs: candles.last.openTimeMs,
        );

        pagesDownloaded++;
        candlesDownloaded += candles.length;
        earliestOpenTimeMs = pageEarliest;
        _emitQuality(report);
        _emitCandles(candles);

        if (candles.length < pageSize || pageEarliest <= 1) {
          reachedBeginning = true;
          break;
        }
        cursor = pageEarliest - 1;

        if (pageIndex + 1 < maxPages) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      }
    } finally {
      _archiveBackfillRunning = false;
    }

    return HistoricalArchiveBackfillResult(
      interval: interval,
      pagesDownloaded: pagesDownloaded,
      candlesDownloaded: candlesDownloaded,
      earliestOpenTimeMs: earliestOpenTimeMs,
      reachedBeginning: reachedBeginning,
      stoppedForStorage: stoppedForStorage,
    );
  }

  Future<dynamic> _getJson(Uri uri) async {
    final request = await _httpClient.getUrl(uri).timeout(
          const Duration(seconds: 12),
        );
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');

    final response = await request.close().timeout(
          const Duration(seconds: 15),
        );
    final body = await response.transform(utf8.decoder).join().timeout(
          const Duration(seconds: 20),
        );

    if (response.statusCode != HttpStatus.ok) {
      throw _MarketDataHttpException(
        statusCode: response.statusCode,
        retryAfter: _parseRetryAfter(
          response.headers.value('retry-after'),
        ),
      );
    }

    return jsonDecode(body);
  }

  void _scheduleReconnect(String detail) {
    if (!_started || _reconnectTimer != null) return;

    _emitStatus(MarketConnectionStatus.reconnecting, detail: detail);
    _connectionRotationTimer?.cancel();
    _connectionRotationTimer = null;

    final exponent = _retryAttempt > 6 ? 6 : _retryAttempt;
    final unboundedDelaySeconds = 1 << exponent;
    final delaySeconds =
        unboundedDelaySeconds > 60 ? 60 : unboundedDelaySeconds;
    _retryAttempt++;

    final oldSubscription = _socketSubscription;
    _socketSubscription = null;
    if (oldSubscription != null) {
      unawaited(oldSubscription.cancel());
    }

    final oldChannel = _channel;
    _channel = null;
    if (oldChannel != null) {
      unawaited(oldChannel.sink.close());
    }

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _reconnectTimer = null;
      unawaited(_connect());
    });
  }

  void _emitCandle(Candle candle) {
    if (!_events.isClosed) {
      _events.add(MarketCandleEvent(candle));
    }
  }

  void _emitCandles(Iterable<Candle> candles) {
    if (_events.isClosed) return;
    final values = candles.toList(growable: false);
    if (values.isNotEmpty) {
      _events.add(MarketCandlesEvent(values));
    }
  }

  void _emitQuality(CandleIntegrityReport report) {
    if (!_events.isClosed) {
      _events.add(MarketDataQualityEvent(report));
    }
  }

  void _emitStatus(
    MarketConnectionStatus status, {
    String? detail,
  }) {
    _lastStatus = status;
    if (!_events.isClosed) {
      _events.add(MarketStatusEvent(status, detail: detail));
    }
  }
}
