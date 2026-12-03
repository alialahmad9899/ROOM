import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/data/market_data/binance_market_data_source.dart';
import 'package:orbit_ai/domain/market/candle.dart';
import 'package:orbit_ai/domain/market/market_interval.dart';
import 'package:orbit_ai/domain/market/market_feed_event.dart';

void main() {
  test('rejects a WebSocket rotation interval of 24 hours or longer', () {
    expect(
      () => BinanceMarketDataSource(
        connectionRotationDelay: const Duration(hours: 24),
      ),
      throwsArgumentError,
    );
  });

  test(
    'waits for Retry-After from the server-clock endpoint before fetching history',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final sockets = <WebSocket>[];
      var timeRequests = 0;
      var klineRequests = 0;
      DateTime? clockRateLimitedAt;
      DateTime? historyRequestedAt;
      final historyRequested = Completer<void>();

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          sockets.add(socket);
          socket.listen((_) {}, onDone: () {}, onError: (Object _) {});
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          timeRequests++;
          if (timeRequests == 1) {
            clockRateLimitedAt = DateTime.now().toUtc();
            request.response.headers.set('retry-after', '1');
            request.response.statusCode = HttpStatus.tooManyRequests;
            request.response.write(
              jsonEncode({'code': -1003, 'msg': 'Temporary rate limit'}),
            );
          } else {
            request.response.write(
              jsonEncode({
                'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
              }),
            );
          }
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          klineRequests++;
          historyRequestedAt = DateTime.now().toUtc();
          request.response.write('[]');
          await request.response.close();
          if (!historyRequested.isCompleted) historyRequested.complete();
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final source = BinanceMarketDataSource(
        intervals: [MarketInterval.fifteenMinutes],
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
        backfillRetryBaseDelay: const Duration(milliseconds: 20),
        backfillRetryMaxDelay: const Duration(milliseconds: 100),
      );
      final subscription = source.events.listen((_) {});

      try {
        await source.start();
        await historyRequested.future.timeout(const Duration(seconds: 5));

        expect(timeRequests, 2);
        expect(klineRequests, 1);
        expect(source.isServerClockSynchronized, isTrue);
        expect(clockRateLimitedAt, isNotNull);
        expect(historyRequestedAt, isNotNull);
        expect(
          historyRequestedAt!.difference(clockRateLimitedAt!).inMilliseconds,
          greaterThanOrEqualTo(900),
        );
      } finally {
        await subscription.cancel();
        await source.dispose();
        for (final socket in sockets) {
          try {
            await socket.close();
          } catch (_) {
            // The source may already have closed the socket.
          }
        }
        await server.close(force: true);
      }
    },
  );

  test(
    'retries historical REST after a temporary 429 while WebSocket stays up',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var klineRequests = 0;
      DateTime? rateLimitedAt;
      DateTime? retriedAt;
      final interval = MarketInterval.fifteenMinutes;
      final intervalMs = interval.duration.inMilliseconds;
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      final firstOpen = (now ~/ intervalMs) * intervalMs - intervalMs * 3;
      final rows = [
        for (var index = 0; index < 3; index++)
          [
            firstOpen + index * intervalMs,
            '42000',
            '42200',
            '41900',
            '42100',
            '12',
            firstOpen + index * intervalMs + intervalMs - 1,
            '0',
            '2',
            '10',
            '10',
            '0',
          ],
      ];

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          socket.listen(
            (_) {},
            onDone: () {
              unawaited(socket.close());
            },
            onError: (Object _) {
              unawaited(socket.close());
            },
          );
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          request.response.write(
            jsonEncode({
              'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
            }),
          );
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          klineRequests++;
          if (klineRequests == 1) {
            rateLimitedAt = DateTime.now().toUtc();
            request.response.headers.set('retry-after', '1');
            request.response.statusCode = HttpStatus.tooManyRequests;
            request.response.write(
              jsonEncode({'code': -1003, 'msg': 'Temporary rate limit'}),
            );
          } else {
            retriedAt = DateTime.now().toUtc();
            request.response.write(jsonEncode(rows));
          }
          await request.response.close();
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final receivedCandles = Completer<List<Candle>>();
      final source = BinanceMarketDataSource(
        intervals: [interval],
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
        backfillRetryBaseDelay: const Duration(milliseconds: 20),
        backfillRetryMaxDelay: const Duration(milliseconds: 100),
      );
      final subscription = source.events.listen((event) {
        if (event is MarketCandlesEvent && !receivedCandles.isCompleted) {
          receivedCandles.complete(event.candles);
        }
      });

      try {
        await source.start();
        final candles = await receivedCandles.future.timeout(
          const Duration(seconds: 3),
        );

        expect(source.isServerClockSynchronized, isTrue);
        expect(source.serverClockOffsetMs, isNotNull);
        expect(klineRequests, 2);
        expect(rateLimitedAt, isNotNull);
        expect(retriedAt, isNotNull);
        expect(
          retriedAt!.difference(rateLimitedAt!).inMilliseconds,
          greaterThanOrEqualTo(900),
        );
        expect(candles, hasLength(3));
        expect(candles.first.openTimeMs, firstOpen);
        expect(candles.last.openTimeMs, firstOpen + intervalMs * 2);
      } finally {
        await subscription.cancel();
        await source.dispose();
        await server.close(force: true);
      }
    },
  );
  test(
    'uses exponential REST backoff when a 429 response has no Retry-After',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final sockets = <WebSocket>[];
      var klineRequests = 0;
      DateTime? rateLimitedAt;
      DateTime? retriedAt;
      final retried = Completer<void>();

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          sockets.add(socket);
          socket.listen((_) {}, onDone: () {}, onError: (Object _) {});
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          request.response.write(
            jsonEncode({
              'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
            }),
          );
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          klineRequests++;
          if (klineRequests == 1) {
            rateLimitedAt = DateTime.now().toUtc();
            request.response.statusCode = HttpStatus.tooManyRequests;
          } else {
            retriedAt = DateTime.now().toUtc();
          }
          request.response.write('[]');
          await request.response.close();
          if (klineRequests >= 2 && !retried.isCompleted) {
            retried.complete();
          }
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final source = BinanceMarketDataSource(
        intervals: [MarketInterval.fifteenMinutes],
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
        backfillRetryBaseDelay: const Duration(milliseconds: 100),
        backfillRetryMaxDelay: const Duration(milliseconds: 200),
      );
      final subscription = source.events.listen((_) {});

      try {
        await source.start();
        await retried.future.timeout(const Duration(seconds: 3));

        expect(klineRequests, 2);
        expect(rateLimitedAt, isNotNull);
        expect(retriedAt, isNotNull);
        final delay = retriedAt!.difference(rateLimitedAt!).inMilliseconds;
        expect(delay, greaterThanOrEqualTo(80));
      } finally {
        await subscription.cancel();
        await source.dispose();
        for (final socket in sockets) {
          try {
            await socket.close();
          } catch (_) {
            // The source may already have closed the socket.
          }
        }
        await server.close(force: true);
      }
    },
  );

  test(
    'reconnects the market WebSocket after the server closes the stream',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final sockets = <WebSocket>[];
      var streamConnections = 0;
      var klineRequests = 0;
      final firstConnected = Completer<void>();
      final reconnected = Completer<void>();
      final reconciledAfterReconnect = Completer<void>();

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          streamConnections++;
          sockets.add(socket);
          socket.listen(
            (_) {},
            onDone: () {},
            onError: (Object _) {},
          );
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          request.response.write(
            jsonEncode({
              'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
            }),
          );
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          klineRequests++;
          if (klineRequests >= 2 &&
              !reconciledAfterReconnect.isCompleted) {
            reconciledAfterReconnect.complete();
          }
          request.response.write('[]');
          await request.response.close();
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final source = BinanceMarketDataSource(
        intervals: [MarketInterval.fifteenMinutes],
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
      );
      var connectedEvents = 0;
      final subscription = source.events.listen((event) {
        if (event is MarketStatusEvent &&
            event.status == MarketConnectionStatus.connected) {
          connectedEvents++;
          if (connectedEvents == 1 && !firstConnected.isCompleted) {
            firstConnected.complete();
          } else if (connectedEvents >= 2 && !reconnected.isCompleted) {
            reconnected.complete();
          }
        }
      });

      try {
        await source.start();
        await firstConnected.future.timeout(const Duration(seconds: 3));
        expect(streamConnections, 1);

        await sockets.first.close();
        await reconnected.future.timeout(const Duration(seconds: 6));
        await reconciledAfterReconnect.future.timeout(
          const Duration(seconds: 8),
        );

        expect(streamConnections, greaterThanOrEqualTo(2));
        expect(connectedEvents, greaterThanOrEqualTo(2));
        expect(klineRequests, greaterThanOrEqualTo(2));
      } finally {
        await subscription.cancel();
        await source.dispose();
        for (final socket in sockets) {
          try {
            await socket.close();
          } catch (_) {
            // The socket may already be closed by the test or source.
          }
        }
        await server.close(force: true);
      }
    },
  );

  test(
    'rotates the WebSocket connection proactively and reconciles REST history',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final sockets = <WebSocket>[];
      var streamConnections = 0;
      var klineRequests = 0;
      final firstConnected = Completer<void>();
      final rotationRequested = Completer<void>();
      final reconnected = Completer<void>();
      final reconciledAfterRotation = Completer<void>();

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          streamConnections++;
          sockets.add(socket);
          socket.listen((_) {}, onDone: () {}, onError: (Object _) {});
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          request.response.write(
            jsonEncode({
              'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
            }),
          );
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          klineRequests++;
          if (klineRequests >= 2 && !reconciledAfterRotation.isCompleted) {
            reconciledAfterRotation.complete();
          }
          request.response.write('[]');
          await request.response.close();
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final source = BinanceMarketDataSource(
        intervals: [MarketInterval.fifteenMinutes],
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
        connectionRotationDelay: const Duration(milliseconds: 50),
      );
      final subscription = source.events.listen((event) {
        if (event is MarketStatusEvent) {
          if (event.status == MarketConnectionStatus.connected) {
            if (!firstConnected.isCompleted) {
              firstConnected.complete();
            } else if (!reconnected.isCompleted) {
              reconnected.complete();
            }
          }
          if (event.status == MarketConnectionStatus.reconnecting &&
              event.detail?.contains('تجديد استباقي') == true &&
              !rotationRequested.isCompleted) {
            rotationRequested.complete();
          }
        }
      });

      try {
        await source.start();
        await firstConnected.future.timeout(const Duration(seconds: 3));
        await rotationRequested.future.timeout(const Duration(seconds: 3));
        await reconnected.future.timeout(const Duration(seconds: 6));
        await reconciledAfterRotation.future.timeout(
          const Duration(seconds: 8),
        );

        expect(streamConnections, greaterThanOrEqualTo(2));
        expect(klineRequests, greaterThanOrEqualTo(2));
      } finally {
        await subscription.cancel();
        await source.dispose();
        for (final socket in sockets) {
          try {
            await socket.close();
          } catch (_) {
            // The socket may already have been closed during rotation.
          }
        }
        await server.close(force: true);
      }
    },
  );

  test(
    'honors Retry-After before continuing pages for another interval',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final sockets = <WebSocket>[];
      var streamConnections = 0;
      var fifteenMinuteRequests = 0;
      var oneHourRequests = 0;
      DateTime? rateLimitedAt;
      DateTime? retriedAt;
      final reconnected = Completer<void>();
      final retriedOneHour = Completer<void>();

      final fifteenMinutes = MarketInterval.fifteenMinutes;
      final oneHour = MarketInterval.oneHour;
      final fifteenMinuteMs = fifteenMinutes.duration.inMilliseconds;
      final oneHourMs = oneHour.duration.inMilliseconds;
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      final fifteenMinuteOpen =
          (nowMs ~/ fifteenMinuteMs) * fifteenMinuteMs -
              fifteenMinuteMs * 2000;
      final oneHourOpen =
          (nowMs ~/ oneHourMs) * oneHourMs - oneHourMs * 5;
      final firstIntervalRows = [
        for (var index = 0; index < 1000; index++)
          [
            fifteenMinuteOpen + index * fifteenMinuteMs,
            '42000',
            '42200',
            '41900',
            '42100',
            '12',
            fifteenMinuteOpen + index * fifteenMinuteMs + fifteenMinuteMs - 1,
            '0',
            '2',
            '10',
            '10',
            '0',
          ],
      ];

      server.listen((request) async {
        if (request.uri.path == '/stream') {
          final socket = await WebSocketTransformer.upgrade(request);
          sockets.add(socket);
          streamConnections++;
          if (streamConnections >= 2 && !reconnected.isCompleted) {
            reconnected.complete();
          }
          socket.listen((_) {}, onDone: () {}, onError: (Object _) {});
          return;
        }

        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/api/v3/time') {
          request.response.write(
            jsonEncode({
              'serverTime': DateTime.now().toUtc().millisecondsSinceEpoch,
            }),
          );
          await request.response.close();
          return;
        }

        if (request.uri.path == '/api/v3/klines') {
          final interval = request.uri.queryParameters['interval'];
          if (interval == fifteenMinutes.exchangeCode) {
            fifteenMinuteRequests++;
            request.response.write(
              jsonEncode(
                fifteenMinuteRequests == 1 ? firstIntervalRows : <Object>[],
              ),
            );
            await request.response.close();
            return;
          }

          if (interval == oneHour.exchangeCode) {
            oneHourRequests++;
            var signalRetry = false;
            if (oneHourRequests == 1) {
              rateLimitedAt = DateTime.now().toUtc();
              request.response.headers.set(
                'retry-after',
                HttpDate.format(
                  DateTime.now().toUtc().add(const Duration(seconds: 4)),
                ),
              );
              request.response.statusCode = HttpStatus.tooManyRequests;
            } else {
              retriedAt = DateTime.now().toUtc();
              signalRetry = true;
            }
            request.response.write('[]');
            await request.response.close();
            if (!signalRetry && oneHourRequests == 1) {
              // Simulate a WebSocket reconnect during Retry-After. It must not
              // force an early historical REST request.
              await sockets.first.close();
            }
            if (signalRetry && !retriedOneHour.isCompleted) {
              retriedOneHour.complete();
            }
            return;
          }
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });

      final source = BinanceMarketDataSource(
        intervals: [fifteenMinutes, oneHour],
        resumeFromOpenTimeMs: {
          fifteenMinutes: fifteenMinuteOpen,
          oneHour: oneHourOpen,
        },
        restHost: InternetAddress.loopbackIPv4.address,
        restScheme: 'http',
        restPort: server.port,
        webSocketHost: InternetAddress.loopbackIPv4.address,
        webSocketScheme: 'ws',
        webSocketPort: server.port,
        maxHistoricalPagesPerInterval: 1,
      );
      final subscription = source.events.listen((_) {});

      try {
        await source.start();
        await reconnected.future.timeout(const Duration(seconds: 5));
        await retriedOneHour.future.timeout(const Duration(seconds: 8));

        expect(streamConnections, greaterThanOrEqualTo(2));
        expect(fifteenMinuteRequests, greaterThanOrEqualTo(2));
        expect(oneHourRequests, 2);
        expect(rateLimitedAt, isNotNull);
        expect(retriedAt, isNotNull);
        expect(
          retriedAt!.difference(rateLimitedAt!).inMilliseconds,
          greaterThanOrEqualTo(2800),
        );
      } finally {
        await subscription.cancel();
        await source.dispose();
        for (final socket in sockets) {
          try {
            await socket.close();
          } catch (_) {
            // The source may already have closed the rotated socket.
          }
        }
        await server.close(force: true);
      }
    },
  );

  test('does not claim the source clock is synchronized after a failed time request',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/stream') {
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen(
          (_) {},
          onDone: () => unawaited(socket.close()),
          onError: (Object _) => unawaited(socket.close()),
          cancelOnError: true,
        );
        return;
      }
      if (request.uri.path == '/api/v3/time') {
        request.response.statusCode = HttpStatus.serviceUnavailable;
        await request.response.close();
        return;
      }
      if (request.uri.path == '/api/v3/klines') {
        request.response.write('[]');
        await request.response.close();
        return;
      }
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
    });

    final source = BinanceMarketDataSource(
      intervals: [MarketInterval.fifteenMinutes],
      restHost: InternetAddress.loopbackIPv4.address,
      restScheme: 'http',
      restPort: server.port,
      webSocketHost: InternetAddress.loopbackIPv4.address,
      webSocketScheme: 'ws',
      webSocketPort: server.port,
    );

    try {
      await source.start();
      expect(source.isServerClockSynchronized, isFalse);
      expect(source.serverClockOffsetMs, isNull);
    } finally {
      await source.dispose();
      await server.close(force: true);
    }
  });

}
