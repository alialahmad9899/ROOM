import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/market_data/gcc_brokers_mcp_quote_source.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';

void main() {
  test('initializes MCP once and reads a batch of four GCC Standard quotes', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final receivedMethods = <String>[];
    final receivedSessions = <String?>[];
    final receivedSymbols = <String>[];

    final serverSubscription = server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final payload = jsonDecode(body) as Map<String, dynamic>;
      final method = payload['method'] as String;
      receivedMethods.add(method);
      receivedSessions.add(request.headers.value('Mcp-Session-Id'));

      request.response.headers.set('Mcp-Session-Id', 'orbit-test-session');
      request.response.headers.contentType = ContentType.json;

      if (method == 'initialize') {
        request.response.write(jsonEncode({
          'jsonrpc': '2.0',
          'id': payload['id'],
          'result': {
            'protocolVersion': '2025-11-25',
            'capabilities': {'tools': {}},
            'serverInfo': {'name': 'GCC Brokers', 'version': '1.0.0'},
          },
        }));
      } else if (method == 'notifications/initialized') {
        request.response.statusCode = HttpStatus.accepted;
      } else if (method == 'tools/call') {
        final params = payload['params'] as Map<String, dynamic>;
        final arguments = params['arguments'] as Map<String, dynamic>;
        receivedSymbols.addAll((arguments['instruments'] as List).cast<String>());
        request.response.write(jsonEncode({
          'jsonrpc': '2.0',
          'id': payload['id'],
          'result': {
            'content': [
              {
                'type': 'text',
                'text': jsonEncode({
                  'quotes': [
                    {
                      'symbol': 'XAUUSD',
                      'bid': 3662.60,
                      'ask': 3662.98,
                      'quote_time_utc': '2026-12-15T10:00:00Z',
                      'is_live': true,
                    },
                    {
                      'symbol': 'XAGUSD',
                      'bid': 31.10,
                      'ask': 31.14,
                      'quote_time_utc': '2026-12-15T10:00:00Z',
                      'is_live': true,
                    },
                    {
                      'symbol': 'USOIL',
                      'bid': 62.10,
                      'ask': 62.14,
                      'quote_time_utc': '2026-12-15T10:00:00Z',
                      'is_live': false,
                    },
                    {
                      'symbol': 'US100',
                      'bid': 24500.1,
                      'ask': 24501.1,
                      'quote_time_utc': '2026-12-15T10:00:00Z',
                      'is_live': true,
                    },
                  ],
                }),
              },
            ],
          },
        }));
      } else {
        request.response.statusCode = HttpStatus.badRequest;
      }
      await request.response.close();
    });

    final source = GccBrokersMcpQuoteSource(
      endpoint: Uri.parse('http://127.0.0.1:${server.port}/mcp'),
      requestTimeout: const Duration(seconds: 3),
      pollingInterval: const Duration(seconds: 5),
      clock: () => DateTime.utc(2026, 12, 15, 10, 0, 1),
    );

    try {
      final quotes = await source.loadQuotes([
        MarketCatalog.gccGoldXauUsd,
        MarketCatalog.gccSilverXagUsd,
        MarketCatalog.gccOilUsoil,
        MarketCatalog.gccNasdaqUs100,
      ]);

      expect(quotes, hasLength(4));
      expect(quotes.first.sourceId, 'gcc_brokers_mcp_standard_quotes');
      expect(quotes.first.bid, 3662.60);
      expect(quotes.first.ask, 3662.98);
      expect(quotes.first.isLive, isTrue);
      expect(quotes.singleWhere((quote) => quote.symbol == 'USOIL').isLive, isFalse);
      expect(receivedMethods, [
        'initialize',
        'notifications/initialized',
        'tools/call',
      ]);
      expect(receivedSessions[1], 'orbit-test-session');
      expect(receivedSessions[2], 'orbit-test-session');
      expect(receivedSymbols, ['XAUUSD', 'XAGUSD', 'USOIL', 'US100']);
    } finally {
      await source.dispose();
      await serverSubscription.cancel();
      await server.close(force: true);
    }
  });

  test('rejects quote rows without a source timestamp or with invalid bid/ask', () {
    final instrument = MarketCatalog.gccGoldXauUsd;
    expect(
      () => GccBrokersMcpQuoteSource.parseQuotesResult(
        {
          'content': [
            {
              'type': 'text',
              'text': jsonEncode({
                'quotes': [
                  {'symbol': 'XAUUSD', 'bid': 3662.6, 'ask': 3662.98},
                ],
              }),
            },
          ],
        },
        instruments: [instrument],
        receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 1),
      ),
      throwsFormatException,
    );

    expect(
      () => GccBrokersMcpQuoteSource.parseQuotesResult(
        {
          'content': [
            {
              'type': 'text',
              'text': jsonEncode({
                'quotes': [
                  {
                    'symbol': 'XAUUSD',
                    'bid': 3663,
                    'ask': 3662,
                    'quote_time_utc': '2026-12-15T10:00:00Z',
                  },
                ],
              }),
            },
          ],
        },
        instruments: [instrument],
        receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 1),
      ),
      throwsFormatException,
    );
  });

  test('parses a Markdown price table as a fallback MCP response', () {
    final quotes = GccBrokersMcpQuoteSource.parseQuotesResult(
      {
        'content': [
          {
            'type': 'text',
            'text': '''
| Symbol | Bid | Ask | Quote Time UTC | Live |
| --- | ---: | ---: | --- | --- |
| XAUUSD | 3662.60 | 3662.98 | 2026-12-15T10:00:00Z | live |
''',
          },
        ],
      },
      instruments: [MarketCatalog.gccGoldXauUsd],
      receivedAtUtc: DateTime.utc(2026, 12, 15, 10, 0, 1),
    );

    expect(quotes.single.symbol, 'XAUUSD');
    expect(quotes.single.isLive, isTrue);
    expect(quotes.single.spread, closeTo(0.38, 1e-10));
  });
}
