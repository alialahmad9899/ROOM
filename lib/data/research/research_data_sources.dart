import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../domain/research/research_models.dart';

abstract interface class NewsArticleSource {
  String get sourceId;

  Future<List<NewsArticleRecord>> fetchArticles({
    required String query,
    int limit = 50,
  });

  Future<void> dispose();
}

abstract interface class EconomicCalendarSource {
  String get sourceId;

  Future<List<EconomicCalendarEventRecord>> fetchCalendar({
    required List<String> countries,
    required DateTime startUtc,
    required DateTime endUtc,
  });

  Future<void> dispose();
}

/// GDELT DOC 2.0 metadata-only article source.
///
/// The GDELT seendate value is retained as provider-observed time. The
/// publisher publication time remains null because the source field is not
/// treated as proof of the publisher's original timestamp. Article bodies are
/// never fetched or copied.
class GdeltDocNewsSource implements NewsArticleSource {
  GdeltDocNewsSource({
    HttpClient? client,
    DateTime Function()? clock,
    this.minimumRequestInterval = const Duration(seconds: 5),
  })  : _ownsClient = client == null,
        _client = client ?? HttpClient()..connectionTimeout = const Duration(seconds: 12),
        _clock = clock ?? DateTime.now {
    if (minimumRequestInterval < const Duration(seconds: 5)) {
      throw ArgumentError.value(
        minimumRequestInterval,
        'minimumRequestInterval',
        'Must be at least five seconds to keep requests conservative.',
      );
    }
  }

  static const _host = 'api.gdeltproject.org';
  static const _path = '/api/v2/doc/doc';

  final HttpClient _client;
  final bool _ownsClient;
  final DateTime Function() _clock;
  final Duration minimumRequestInterval;

  DateTime? _lastRequestAtUtc;
  Future<void> _rateQueue = Future<void>.value();
  bool _disposed = false;

  @override
  String get sourceId => 'gdelt_doc_2';

  @override
  Future<List<NewsArticleRecord>> fetchArticles({
    required String query,
    int limit = 50,
  }) async {
    if (_disposed) throw StateError('GDELT source has been disposed.');
    if (query.trim().isEmpty || query.length > 500) {
      throw ArgumentError.value(
        query,
        'query',
        'Must contain 1–500 characters.',
      );
    }
    if (limit < 1 || limit > 250) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 250.');
    }
    await _waitForRateLimit();

    final uri = Uri.https(_host, _path, {
      'query': query,
      'mode': 'ArtList',
      'format': 'json',
      'maxrecords': '$limit',
      'sort': 'DateDesc',
    });
    final request = await _client.getUrl(uri).timeout(
          const Duration(seconds: 20),
        );
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(
          const Duration(seconds: 30),
        );
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw HttpException(
        'GDELT returned HTTP ' + response.statusCode.toString() + '.',
        uri: uri,
      );
    }
    final body = await response.transform(utf8.decoder).join();
    if (body.length > 4 * 1024 * 1024) {
      throw const FormatException('GDELT response exceeded four megabytes.');
    }
    return parseArticlesJson(body, receivedAtUtc: _clock().toUtc());
  }

  static List<NewsArticleRecord> parseArticlesJson(
    String body, {
    required DateTime receivedAtUtc,
  }) {
    if (!receivedAtUtc.isUtc) {
      throw ArgumentError.value(receivedAtUtc, 'receivedAtUtc', 'Must be UTC.');
    }
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('GDELT response must be a JSON object.');
    }
    final rawArticles = decoded['articles'];
    if (rawArticles is! List) {
      throw const FormatException('GDELT response does not contain articles.');
    }
    final articles = <NewsArticleRecord>[];
    for (final raw in rawArticles) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('GDELT article entry is not an object.');
      }
      final title = raw['title'];
      final url = raw['url'];
      final seendate = raw['seendate'];
      if (title is! String || url is! String || seendate is! String) {
        throw const FormatException(
          'GDELT article is missing required fields.',
        );
      }
      final uri = Uri.tryParse(url);
      if (uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        throw const FormatException('GDELT article URL is invalid.');
      }
      final observedAt = _parseGdeltSeenDate(seendate);
      final articleId =
          sha256.convert(utf8.encode('gdelt_doc_2|' + url)).toString();
      final article = NewsArticleRecord(
        articleId: articleId,
        sourceId: 'gdelt_doc_2',
        title: title,
        url: url,
        publisherDomain: (raw['domain'] as String?) ?? uri.host,
        providerObservedAtUtc: observedAt,
        receivedAtUtc: receivedAtUtc,
        language: raw['language'] as String?,
        sourceCountry: raw['sourcecountry'] as String?,
        metadataJson: jsonEncode({
          'provider': 'GDELT DOC 2.0',
          'attributionRequired': true,
          'articleBodyStored': false,
        }),
      );
      article.validate();
      articles.add(article);
    }
    return List.unmodifiable(articles);
  }

  Future<void> _waitForRateLimit() async {
    final previous = _rateQueue;
    final gate = Completer<void>();
    _rateQueue = gate.future;
    await previous;
    try {
      final last = _lastRequestAtUtc;
      if (last != null) {
        final remaining =
            minimumRequestInterval - _clock().toUtc().difference(last);
        if (remaining > Duration.zero) {
          await Future<void>.delayed(remaining);
        }
      }
      _lastRequestAtUtc = _clock().toUtc();
    } finally {
      gate.complete();
    }
  }

  static DateTime _parseGdeltSeenDate(String value) {
    final match = RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$')
        .firstMatch(value);
    if (match == null) {
      throw FormatException('Invalid GDELT seendate: ' + value);
    }
    return DateTime.utc(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
    );
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    if (_ownsClient) _client.close(force: true);
  }
}

/// Trading Economics economic calendar adapter.
///
/// The API key is injected by the caller from protected runtime configuration.
/// It is sent in the Authorization header and is never placed in a URL, stored
/// in a research record, or included in an exception message.
class TradingEconomicsCalendarSource implements EconomicCalendarSource {
  TradingEconomicsCalendarSource({
    required String apiKey,
    HttpClient? client,
    DateTime Function()? clock,
  })  : _apiKey = apiKey.trim(),
        _ownsClient = client == null,
        _client = client ?? HttpClient()..connectionTimeout = const Duration(seconds: 12),
        _clock = clock ?? DateTime.now {
    if (_apiKey.isEmpty || _apiKey.length > 512) {
      throw ArgumentError('A valid Trading Economics API key is required.');
    }
  }

  static const _host = 'api.tradingeconomics.com';

  final String _apiKey;
  final HttpClient _client;
  final bool _ownsClient;
  final DateTime Function() _clock;
  bool _disposed = false;

  @override
  String get sourceId => 'trading_economics_calendar';

  @override
  Future<List<EconomicCalendarEventRecord>> fetchCalendar({
    required List<String> countries,
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    if (_disposed) throw StateError('Trading Economics source is disposed.');
    if (countries.isEmpty ||
        countries.length > 20 ||
        countries.any((country) => country.trim().isEmpty)) {
      throw ArgumentError('One to twenty country names are required.');
    }
    if (!startUtc.isUtc ||
        !endUtc.isUtc ||
        !endUtc.isAfter(startUtc) ||
        endUtc.difference(startUtc) > const Duration(days: 366)) {
      throw ArgumentError(
        'Calendar range must be UTC and no longer than one year.',
      );
    }
    final countryPath = countries.join(',');
    final start = _formatDate(startUtc);
    final end = _formatDate(endUtc);
    final uri = Uri.https(
      _host,
      '/calendar/country/' + countryPath + '/' + start + '/' + end,
      {'f': 'json'},
    );
    final request = await _client.getUrl(uri).timeout(
          const Duration(seconds: 20),
        );
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.authorizationHeader, _apiKey);
    final response = await request.close().timeout(
          const Duration(seconds: 30),
        );
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw HttpException(
        'Trading Economics returned HTTP ' +
            response.statusCode.toString() + '.',
        uri: Uri.https(_host, '/calendar'),
      );
    }
    final body = await response.transform(utf8.decoder).join();
    if (body.length > 8 * 1024 * 1024) {
      throw const FormatException(
        'Trading Economics calendar response exceeded eight megabytes.',
      );
    }
    return parseCalendarJson(body, receivedAtUtc: _clock().toUtc());
  }

  static List<EconomicCalendarEventRecord> parseCalendarJson(
    String body, {
    required DateTime receivedAtUtc,
  }) {
    if (!receivedAtUtc.isUtc) {
      throw ArgumentError.value(receivedAtUtc, 'receivedAtUtc', 'Must be UTC.');
    }
    final decoded = jsonDecode(body);
    if (decoded is! List) {
      throw const FormatException(
        'Trading Economics calendar response must be a JSON array.',
      );
    }
    final events = <EconomicCalendarEventRecord>[];
    for (final raw in decoded) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Calendar event entry is not an object.');
      }
      final calendarId = raw['CalendarID'] ?? raw['CalendarId'];
      final date = raw['Date'];
      final country = raw['Country'];
      final category = raw['Category'];
      final eventName = raw['Event'];
      if (calendarId == null ||
          date is! String ||
          country is! String ||
          category is! String ||
          eventName is! String) {
        throw const FormatException(
          'Calendar event is missing its identity or scheduled time.',
        );
      }
      final precision = _readInt(raw['DateSpan'] ?? '0', 'DateSpan');
      final importance = raw['Importance'] == null
          ? null
          : _readInt(raw['Importance'], 'Importance');
      final eventPath = raw['URL'] as String?;
      final eventUrl = eventPath == null || eventPath.isEmpty
          ? null
          : Uri.https(
              'tradingeconomics.com',
              eventPath.startsWith('/') ? eventPath : '/' + eventPath,
            ).toString();
      final sourceUrl = raw['SourceURL'] as String?;
      final record = EconomicCalendarEventRecord(
        eventId: 'te_calendar:' + calendarId.toString(),
        sourceId: 'trading_economics_calendar',
        country: country,
        category: category,
        eventName: eventName,
        scheduledAtUtc: _parseProviderUtc(date),
        timePrecisionCode: precision,
        importance: importance,
        currency: _optionalString(raw['Currency']),
        actual: _optionalString(raw['Actual']),
        previous: _optionalString(raw['Previous']),
        forecast: _optionalString(raw['Forecast']),
        providerForecast: _optionalString(raw['TEForecast']),
        revised: _optionalString(raw['Revised']),
        unit: _optionalString(raw['Unit']),
        referencePeriod: _optionalString(raw['Reference']),
        sourceName: _optionalString(raw['Source']),
        sourceUrl: sourceUrl == null || sourceUrl.isEmpty ? null : sourceUrl,
        eventUrl: eventUrl,
        providerLastUpdateAtUtc: raw['LastUpdate'] is String
            ? _parseProviderUtc(raw['LastUpdate'] as String)
            : null,
        receivedAtUtc: receivedAtUtc,
        metadataJson: jsonEncode({
          'provider': 'Trading Economics',
          'ticker': raw['Ticker'],
          'symbol': raw['Symbol'],
          'referenceDate': raw['ReferenceDate'],
        }),
      );
      record.validate();
      events.add(record);
    }
    return List.unmodifiable(events);
  }

  static String _formatDate(DateTime value) {
    final utc = value.toUtc();
    return utc.year.toString().padLeft(4, '0') + '-' +
        utc.month.toString().padLeft(2, '0') + '-' +
        utc.day.toString().padLeft(2, '0');
  }

  static DateTime _parseProviderUtc(String value) {
    final trimmed = value.trim();
    final hasOffset =
        RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(trimmed);
    final parsed = DateTime.parse(trimmed);
    if (hasOffset) return parsed.toUtc();

    // Trading Economics documents its calendar Date/LastUpdate fields as UTC
    // but examples omit a trailing Z. Treat that documented naive form as UTC.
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

  static int _readInt(Object value, String field) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Calendar ' + field + ' is invalid.');
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    final normalized = value.toString().trim();
    return normalized.isEmpty ? null : normalized;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    if (_ownsClient) _client.close(force: true);
  }
}
