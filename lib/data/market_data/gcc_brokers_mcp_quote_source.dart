import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/market/market_catalog.dart';
import '../../domain/market/market_quote.dart';
import '../../domain/market/market_quote_source.dart';

/// Read-only client for GCC Brokers' public market-data MCP server.
///
/// The broker documents this tool as Standard-account quotes. The result is
/// therefore labelled as a Standard reference feed and must not be presented
/// as the user's personal Pro/Zero feed. The server exposes quotes only, not
/// historical OHLC candles or order execution.
class GccBrokersMcpQuoteSource implements MarketQuoteSource {
  GccBrokersMcpQuoteSource({
    HttpClient? client,
    Uri? endpoint,
    DateTime Function()? clock,
    this.requestTimeout = const Duration(seconds: 15),
    this.pollingInterval = const Duration(seconds: 15),
  })  : _client = client ?? HttpClient(),
        _ownsClient = client == null,
        _endpoint = endpoint ?? Uri.parse(_defaultEndpoint),
        _clock = clock ?? DateTime.now {
    final localTestHost = _endpoint.host == 'localhost' ||
        _endpoint.host == '127.0.0.1' ||
        _endpoint.host == '::1';
    if (_endpoint.scheme != 'https' &&
        !(_endpoint.scheme == 'http' && localTestHost)) {
      throw ArgumentError.value(
        _endpoint,
        'endpoint',
        'The GCC quote endpoint must use HTTPS.',
      );
    }
    if (requestTimeout <= Duration.zero ||
        pollingInterval < const Duration(seconds: 5)) {
      throw ArgumentError('MCP request timeout or polling interval is invalid.');
    }
    _client.connectionTimeout = requestTimeout;
  }

  static const _defaultEndpoint = 'https://gccbrokers.com/mcp';
  static const _requestedProtocolVersion = '2025-11-25';
  static const _sourceId = 'gcc_brokers_mcp_standard_quotes';

  final HttpClient _client;
  final bool _ownsClient;
  final Uri _endpoint;
  final DateTime Function() _clock;
  final Duration requestTimeout;
  final Duration pollingInterval;

  String? _sessionId;
  String _protocolVersion = _requestedProtocolVersion;
  int _nextRequestId = 0;
  bool _initialized = false;
  bool _disposed = false;
  Future<void>? _initializing;

  @override
  String get sourceId => _sourceId;

  @override
  Future<MarketQuote> loadQuote(MarketInstrument instrument) async {
    final quotes = await loadQuotes([instrument]);
    for (final quote in quotes) {
      if (quote.instrumentId == instrument.id) return quote;
    }
    throw StateError('GCC Brokers did not return a quote for ${instrument.symbol}.');
  }

  @override
  Future<List<MarketQuote>> loadQuotes(
    Iterable<MarketInstrument> instruments,
  ) async {
    _ensureNotDisposed();
    final selected = instruments.toList(growable: false);
    if (selected.isEmpty || selected.length > 10) {
      throw ArgumentError.value(
        selected.length,
        'instruments',
        'GCC Brokers accepts one to ten instruments per request.',
      );
    }
    final ids = <String>{};
    for (final instrument in selected) {
      instrument.validate();
      if (!ids.add(instrument.id)) {
        throw ArgumentError('Duplicate market instrument in quote request.');
      }
    }

    final response = await _callGetPrices(selected);
    final receivedAtUtc = _clock().toUtc();
    return parseQuotesResult(
      response,
      instruments: selected,
      receivedAtUtc: receivedAtUtc,
      sourceId: sourceId,
    );
  }

  /// Parses the MCP tools/call result. Kept public for deterministic tests and
  /// for validating future changes in the broker's response format.
  static List<MarketQuote> parseQuotesResult(
    Object response, {
    required Iterable<MarketInstrument> instruments,
    required DateTime receivedAtUtc,
    String sourceId = _sourceId,
  }) {
    if (!receivedAtUtc.isUtc) {
      throw ArgumentError.value(receivedAtUtc, 'receivedAtUtc', 'Must be UTC.');
    }
    final selected = instruments.toList(growable: false);
    final candidates = _extractPayloadCandidates(response);
    final rows = <Map<String, Object?>>[];
    for (final candidate in candidates) {
      rows.addAll(_extractQuoteRows(candidate));
    }
    if (rows.isEmpty) {
      throw const FormatException(
        'GCC Brokers get_prices returned no recognizable quote rows.',
      );
    }

    final quotes = <MarketQuote>[];
    final seen = <String>{};
    for (final row in rows) {
      final instrument = _resolveInstrument(row, selected);
      if (instrument == null || !seen.add(instrument.id)) continue;
      final normalized = _normalizeKeys(row);
      final bid = _readPrice(
        _firstValue(normalized, const ['bid', 'bidprice', 'bestbid']),
        'bid',
      );
      final ask = _readPrice(
        _firstValue(normalized, const ['ask', 'askprice', 'bestask']),
        'ask',
      );
      final rawTime = _firstValue(
        normalized,
        const [
          'quotetimeutc',
          'asofutc',
          'asof',
          'timestamp',
          'time',
          'updatedat',
          'updatedatutc',
          'lastupdated',
        ],
      );
      if (rawTime == null) {
        throw FormatException(
          'GCC Brokers did not provide a source timestamp for ${instrument.symbol}.',
        );
      }
      final live = _readLiveFlag(normalized);
      final quote = MarketQuote(
        instrumentId: instrument.id,
        symbol: instrument.symbol,
        sourceId: sourceId,
        bid: bid,
        ask: ask,
        asOfUtc: _parseTimestamp(rawTime),
        receivedAtUtc: receivedAtUtc,
        isLive: live,
      );
      quote.validateAgainst(instrument);
      quotes.add(quote);
    }
    if (quotes.isEmpty) {
      throw const FormatException(
        'GCC Brokers returned quotes, but none matched the requested instruments.',
      );
    }
    return List.unmodifiable(quotes);
  }

  @override
  Stream<MarketQuote> watchQuotes(Iterable<MarketInstrument> instruments) async* {
    final selected = instruments.toList(growable: false);
    while (!_disposed) {
      final quotes = await loadQuotes(selected);
      for (final quote in quotes) {
        yield quote;
      }
      await Future<void>.delayed(pollingInterval);
    }
  }

  Future<Map<String, dynamic>> _callGetPrices(
    List<MarketInstrument> instruments,
  ) async {
    await _ensureInitialized();
    final id = ++_nextRequestId;
    final response = await _sendRpc({
      'jsonrpc': '2.0',
      'id': id,
      'method': 'tools/call',
      'params': {
        'name': 'get_prices',
        'arguments': {
          'language': 'en',
          'instruments': instruments.map((item) => item.symbol).toList(),
        },
      },
    }, expectedId: id);
    if (response == null) {
      throw const FormatException('GCC Brokers MCP returned an empty tool response.');
    }
    final error = response['error'];
    if (error is Map) {
      throw StateError(
        'GCC Brokers MCP tools/call failed: ${error['message'] ?? 'unknown error'}.',
      );
    }
    final result = response['result'];
    if (result is! Map<String, dynamic>) {
      throw const FormatException('GCC Brokers MCP response has no result object.');
    }
    if (result['isError'] == true) {
      throw StateError(_contentText(result['content']).isEmpty
          ? 'GCC Brokers get_prices returned an error.'
          : _contentText(result['content']));
    }
    return result;
  }

  Future<void> _ensureInitialized() async {
    _ensureNotDisposed();
    if (_initialized) return;
    final inFlight = _initializing;
    if (inFlight != null) {
      await inFlight;
      return;
    }
    final initialization = _initialize();
    _initializing = initialization;
    try {
      await initialization;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initialize() async {
    final id = ++_nextRequestId;
    final response = await _sendRpc({
      'jsonrpc': '2.0',
      'id': id,
      'method': 'initialize',
      'params': {
        'protocolVersion': _requestedProtocolVersion,
        'capabilities': <String, Object?>{},
        'clientInfo': {
          'name': 'ORBIT AI',
          'version': '0.1.0',
        },
      },
    }, expectedId: id);
    if (response == null) {
      throw const FormatException('GCC Brokers MCP initialize response is empty.');
    }
    if (response['error'] is Map) {
      throw StateError('GCC Brokers MCP initialize failed.');
    }
    final result = response['result'];
    if (result is! Map<String, dynamic>) {
      throw const FormatException('GCC Brokers MCP initialize result is invalid.');
    }
    final version = result['protocolVersion'];
    if (version is String && version.isNotEmpty) {
      const supported = {
        '2025-11-25',
        '2025-06-18',
        '2025-03-26',
      };
      if (!supported.contains(version)) {
        throw FormatException('Unsupported GCC Brokers MCP protocol: $version.');
      }
      _protocolVersion = version;
    }

    await _sendRpc({
      'jsonrpc': '2.0',
      'method': 'notifications/initialized',
    });
    _initialized = true;
  }

  Future<Map<String, dynamic>?> _sendRpc(
    Map<String, Object?> payload, {
    int? expectedId,
  }) async {
    _ensureNotDisposed();
    final request = await _client.postUrl(_endpoint).timeout(requestTimeout);
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json, text/event-stream',
    );
    request.headers.contentType = ContentType.json;
    if (_sessionId != null) {
      request.headers.set('Mcp-Session-Id', _sessionId!);
    }
    if (_initialized || payload['method'] != 'initialize') {
      request.headers.set('MCP-Protocol-Version', _protocolVersion);
    }
    request.add(utf8.encode(jsonEncode(payload)));
    final response = await request.close().timeout(requestTimeout);
    final sessionId = response.headers.value('Mcp-Session-Id');
    if (sessionId != null && sessionId.isNotEmpty) {
      _sessionId = sessionId;
    }
    final contentType = response.headers.contentType?.mimeType ?? '';
    final body = await response.transform(utf8.decoder).join();
    if (body.length > 2 * 1024 * 1024) {
      throw const FormatException('GCC Brokers MCP response exceeded two megabytes.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'GCC Brokers MCP returned HTTP ${response.statusCode}.',
        uri: _endpoint,
      );
    }
    if (body.trim().isEmpty) {
      if (expectedId == null || response.statusCode == HttpStatus.accepted) {
        return null;
      }
      throw const FormatException('GCC Brokers MCP returned an empty response.');
    }

    final messages = _decodeMessages(body, contentType);
    if (messages.isEmpty) {
      throw const FormatException('GCC Brokers MCP response contained no JSON-RPC message.');
    }
    if (expectedId == null) return messages.first;
    for (final message in messages) {
      if (message['id']?.toString() == expectedId.toString()) return message;
    }
    throw const FormatException('GCC Brokers MCP response id did not match the request.');
  }

  static List<Map<String, dynamic>> _decodeMessages(
    String body,
    String contentType,
  ) {
    if (contentType.contains('text/event-stream') ||
        body.trimLeft().startsWith('event:') ||
        body.contains('\ndata:')) {
      final messages = <Map<String, dynamic>>[];
      final blocks = body.split(RegExp(r'\r?\n\r?\n'));
      for (final block in blocks) {
        final data = block
            .split(RegExp(r'\r?\n'))
            .where((line) => line.startsWith('data:'))
            .map((line) => line.substring(5).trimLeft())
            .join('\n')
            .trim();
        if (data.isEmpty || data == '[DONE]') continue;
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) messages.add(decoded);
      }
      return messages;
    }
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return [decoded];
    if (decoded is List) {
      return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    throw const FormatException('GCC Brokers MCP response is not a JSON-RPC object.');
  }

  static List<Object?> _extractPayloadCandidates(Object response) {
    final candidates = <Object?>[];
    if (response is Map<String, dynamic>) {
      final structured = response['structuredContent'];
      if (structured != null) candidates.add(structured);
      final content = response['content'];
      if (content is List) {
        for (final item in content) {
          if (item is Map && item['text'] is String) {
            final parsed = _parseTextPayload(item['text'] as String);
            if (parsed != null) candidates.add(parsed);
          }
        }
      }
      if (structured == null && content == null) candidates.add(response);
    } else {
      candidates.add(response);
    }
    return candidates;
  }

  static Object? _parseTextPayload(String text) {
    var value = text.trim();
    if (value.startsWith('"""')) {
      value = value.substring(3).trimLeft();
    }
    if (value.startsWith('```')) {
      value = value.substring(3).trimLeft();
      if (value.startsWith('json')) value = value.substring(4).trimLeft();
      if (value.endsWith('```')) {
        value = value.substring(0, value.length - 3).trimRight();
      }
    }
    try {
      return jsonDecode(value);
    } on FormatException {
      return _parseMarkdownTable(value);
    }
  }


  static List<Map<String, Object?>>? _parseMarkdownTable(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.contains('|'))
        .toList(growable: false);
    if (lines.length < 2) return null;
    final header = _tableCells(lines.first);
    final normalizedHeaders = header.map(_normalizeKey).toList(growable: false);
    if (!normalizedHeaders.contains('bid') || !normalizedHeaders.contains('ask')) {
      return null;
    }
    final rows = <Map<String, Object?>>[];
    for (final line in lines.skip(1)) {
      if (RegExp(r'^\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)+\|?$').hasMatch(line)) {
        continue;
      }
      final values = _tableCells(line);
      if (values.length != header.length) continue;
      rows.add({
        for (var index = 0; index < header.length; index++)
          header[index]: values[index],
      });
    }
    return rows;
  }

  static List<String> _tableCells(String line) {
    final trimmed = line.replaceFirst(RegExp(r'^\|'), '').replaceFirst(RegExp(r'\|$'), '');
    return trimmed.split('|').map((cell) => cell.trim()).toList(growable: false);
  }

  static List<Map<String, Object?>> _extractQuoteRows(
    Object? payload, {
    int depth = 0,
  }) {
    if (depth > 6) return const [];
    if (payload is List) {
      return [
        for (final item in payload)
          ..._extractQuoteRows(item, depth: depth + 1),
      ];
    }
    if (payload is! Map) return const [];
    final row = <String, Object?>{
      for (final entry in payload.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
    final keys = row.keys.map(_normalizeKey).toSet();
    final hasBid = keys.any((key) => const {'bid', 'bidprice', 'bestbid'}.contains(key));
    final hasAsk = keys.any((key) => const {'ask', 'askprice', 'bestask'}.contains(key));
    if (hasBid && hasAsk) return [row];
    final rows = <Map<String, Object?>>[];
    for (final entry in row.entries) {
      rows.addAll(_extractQuoteRows(entry.value, depth: depth + 1));
    }
    return rows;
  }

  static Map<String, Object?> _normalizeKeys(Map<String, Object?> values) {
    return {
      for (final entry in values.entries)
        _normalizeKey(entry.key): entry.value,
    };
  }

  static String _normalizeKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static Object? _firstValue(
    Map<String, Object?> values,
    List<String> candidates,
  ) {
    for (final candidate in candidates) {
      if (values.containsKey(candidate)) return values[candidate];
    }
    return null;
  }

  static MarketInstrument? _resolveInstrument(
    Map<String, Object?> row,
    List<MarketInstrument> requested,
  ) {
    final values = _normalizeKeys(row);
    final raw = _firstValue(
      values,
      const ['symbol', 'instrument', 'ticker', 'instrumentname', 'name'],
    );
    if (raw is! String) return null;
    final symbol = _normalizeKey(raw);
    String? target;
    if (const {'xauusd', 'xau', 'gold', 'goldusd'}.contains(symbol)) {
      target = 'XAUUSD';
    } else if (const {'xagusd', 'xag', 'silver', 'silverusd'}.contains(symbol)) {
      target = 'XAGUSD';
    } else if (const {'usoil', 'wti', 'wtioil', 'usoilcash'}.contains(symbol)) {
      target = 'USOIL';
    } else if (const {
      'us100',
      'nasdaq',
      'nasdaq100',
      'ustech100',
      'ustech100cash',
    }.contains(symbol)) {
      target = 'US100';
    } else {
      for (final instrument in requested) {
        if (_normalizeKey(instrument.symbol) == symbol) {
          target = instrument.symbol;
          break;
        }
      }
    }
    if (target == null) return null;
    for (final instrument in requested) {
      if (instrument.symbol == target) return instrument;
    }
    return null;
  }

  static double _readPrice(Object? value, String field) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value.replaceAll(',', '').trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('GCC Brokers quote field $field is invalid.');
  }

  static DateTime _parseTimestamp(Object raw) {
    if (raw is num) {
      final value = raw.toDouble();
      final milliseconds = value.abs() >= 100000000000
          ? value.round()
          : (value * 1000).round();
      return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
    }
    if (raw is String) {
      final value = raw.trim();
      final numeric = num.tryParse(value);
      if (numeric != null) return _parseTimestamp(numeric);
      final parsed = DateTime.parse(value);
      final hasTimezone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(value);
      if (hasTimezone) return parsed.toUtc();
      // GCC documents this field as UTC. Some table views omit the Z suffix.
      return DateTime.utc(
        parsed.year,
        parsed.month,
        parsed.day,
        parsed.hour,
        parsed.minute,
        parsed.second,
        parsed.millisecond,
        parsed.microsecond,
      );
    }
    throw const FormatException('GCC Brokers quote timestamp is invalid.');
  }

  static bool _readLiveFlag(Map<String, Object?> values) {
    final raw = _firstValue(
      values,
      const ['islive', 'live', 'marketopen', 'istrading', 'isopen'],
    );
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      switch (raw.trim().toLowerCase()) {
        case 'live':
        case 'open':
        case 'trading':
        case 'true':
        case 'yes':
        case '1':
          return true;
        default:
          return false;
      }
    }
    return false;
  }

  static String _contentText(Object? content) {
    if (content is! List) {
      return '';
    }
    return content
        .whereType<Map>()
        .where((item) => item['text'] is String)
        .map((item) => item['text'] as String)
        .join('\n');
  }

  void _ensureNotDisposed() {
    if (_disposed) {
      throw StateError('GCC Brokers quote source has been disposed.');
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    if (_ownsClient) _client.close(force: true);
  }
}
