import 'market_interval.dart';

class Candle {
  const Candle({
    required this.symbol,
    required this.interval,
    required this.openTimeMs,
    required this.closeTimeMs,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.isClosed,
    required this.eventTimeMs,
    required this.receivedAtMs,
    required this.processedAtMs,
    required this.sourceClockOffsetMs,
    required this.sourceId,
  });

  final String symbol;
  final MarketInterval interval;
  final int openTimeMs;
  final int closeTimeMs;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final bool isClosed;

  /// Source event time in UTC epoch milliseconds.
  final int eventTimeMs;

  /// Local device receive time in UTC epoch milliseconds.
  final int receivedAtMs;

  /// Local device processing time in UTC epoch milliseconds.
  final int processedAtMs;

  /// Estimated source-server time minus local-device time.
  final int sourceClockOffsetMs;

  /// Provider and transport identity (for example, Binance public WebSocket).
  final String sourceId;

  DateTime get openTimeUtc =>
      DateTime.fromMillisecondsSinceEpoch(openTimeMs, isUtc: true);

  DateTime get receivedAtUtc =>
      DateTime.fromMillisecondsSinceEpoch(receivedAtMs, isUtc: true);

  /// Approximate transport delay for live source events.
  int get estimatedLatencyMs {
    final estimate = receivedAtMs + sourceClockOffsetMs - eventTimeMs;
    return estimate < 0 ? 0 : estimate;
  }

  factory Candle.fromBinanceEnvelope(
    Map<String, dynamic> envelope, {
    DateTime? receivedAt,
    DateTime? processedAt,
    int sourceClockOffsetMs = 0,
    String sourceId = 'binance_spot_ws',
  }) {
    final data = envelope['data'];
    final payload = data is Map<String, dynamic> ? data : envelope;
    final rawKline = payload['k'];

    if (rawKline is! Map<String, dynamic>) {
      throw const FormatException('Missing Binance kline payload.');
    }

    final symbol = payload['s'];
    final intervalCode = rawKline['i'];
    if (symbol is! String || symbol.isEmpty || intervalCode is! String) {
      throw const FormatException('Missing symbol or interval.');
    }

    final candle = Candle(
      symbol: symbol,
      interval: MarketInterval.fromExchangeCode(intervalCode),
      openTimeMs: _readInt(rawKline['t'], 'open time'),
      closeTimeMs: _readInt(rawKline['T'], 'close time'),
      open: _readDouble(rawKline['o'], 'open'),
      high: _readDouble(rawKline['h'], 'high'),
      low: _readDouble(rawKline['l'], 'low'),
      close: _readDouble(rawKline['c'], 'close'),
      volume: _readDouble(rawKline['v'], 'volume'),
      isClosed: rawKline['x'] == true,
      eventTimeMs: _readInt(payload['E'], 'event time'),
      receivedAtMs: (receivedAt ?? DateTime.now().toUtc())
          .toUtc()
          .millisecondsSinceEpoch,
      processedAtMs: (processedAt ?? DateTime.now().toUtc())
          .toUtc()
          .millisecondsSinceEpoch,
      sourceClockOffsetMs: sourceClockOffsetMs,
      sourceId: sourceId,
    );

    candle.validate();
    return candle;
  }

  factory Candle.fromBinanceRestRow(
    List<dynamic> row, {
    required String symbol,
    required MarketInterval interval,
    DateTime? receivedAt,
    DateTime? processedAt,
    int sourceClockOffsetMs = 0,
    String sourceId = 'binance_spot_rest',
  }) {
    if (row.length < 7) {
      throw const FormatException('Incomplete Binance REST kline row.');
    }

    final receivedAtMs = (receivedAt ?? DateTime.now().toUtc())
        .toUtc()
        .millisecondsSinceEpoch;
    final openTimeMs = _readInt(row[0], 'open time');
    final closeTimeMs = _readInt(row[6], 'close time');
    final estimatedServerNowMs = receivedAtMs + sourceClockOffsetMs;
    final isClosed = closeTimeMs < estimatedServerNowMs;

    final candle = Candle(
      symbol: symbol,
      interval: interval,
      openTimeMs: openTimeMs,
      closeTimeMs: closeTimeMs,
      open: _readDouble(row[1], 'open'),
      high: _readDouble(row[2], 'high'),
      low: _readDouble(row[3], 'low'),
      close: _readDouble(row[4], 'close'),
      volume: _readDouble(row[5], 'volume'),
      isClosed: isClosed,
      eventTimeMs: isClosed ? closeTimeMs : openTimeMs,
      receivedAtMs: receivedAtMs,
      processedAtMs: (processedAt ?? DateTime.now().toUtc())
          .toUtc()
          .millisecondsSinceEpoch,
      sourceClockOffsetMs: sourceClockOffsetMs,
      sourceId: sourceId,
    );

    candle.validate();
    return candle;
  }

  void validate() {
    if (symbol.isEmpty) {
      throw const FormatException('Symbol cannot be empty.');
    }
    if (openTimeMs <= 0 || closeTimeMs < openTimeMs || eventTimeMs <= 0) {
      throw const FormatException('Invalid candle timestamps.');
    }
    if (open <= 0 || high <= 0 || low <= 0 || close <= 0 || volume < 0) {
      throw const FormatException('Invalid candle price or volume.');
    }
    if (high < low ||
        high < open ||
        high < close ||
        low > open ||
        low > close) {
      throw const FormatException('Inconsistent candle OHLC values.');
    }
  }

  Map<String, Object?> toDatabaseMap() {
    return {
      'symbol': symbol,
      'interval_code': interval.exchangeCode,
      'open_time_ms': openTimeMs,
      'close_time_ms': closeTimeMs,
      'open': open,
      'high': high,
      'low': low,
      'close': close,
      'volume': volume,
      'is_closed': isClosed ? 1 : 0,
      'event_time_ms': eventTimeMs,
      'received_at_ms': receivedAtMs,
      'processed_at_ms': processedAtMs,
      'source_clock_offset_ms': sourceClockOffsetMs,
      'source_id': sourceId,
    };
  }

  factory Candle.fromDatabaseMap(Map<String, Object?> map) {
    return Candle(
      symbol: map['symbol']! as String,
      interval: MarketInterval.fromExchangeCode(
        map['interval_code']! as String,
      ),
      openTimeMs: map['open_time_ms']! as int,
      closeTimeMs: map['close_time_ms']! as int,
      open: (map['open']! as num).toDouble(),
      high: (map['high']! as num).toDouble(),
      low: (map['low']! as num).toDouble(),
      close: (map['close']! as num).toDouble(),
      volume: (map['volume']! as num).toDouble(),
      isClosed: (map['is_closed']! as int) == 1,
      eventTimeMs: map['event_time_ms']! as int,
      receivedAtMs: map['received_at_ms']! as int,
      processedAtMs: map['processed_at_ms']! as int,
      sourceClockOffsetMs: (map['source_clock_offset_ms'] as int?) ?? 0,
      sourceId: map['source_id']! as String,
    );
  }

  static int _readInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse('$value');
    if (parsed != null) return parsed;
    throw FormatException('Invalid $field.');
  }

  static double _readDouble(Object? value, String field) {
    final parsed = value is num ? value.toDouble() : double.tryParse('$value');
    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Invalid $field.');
    }
    return parsed;
  }
}
