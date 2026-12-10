import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';

void main() {
  group('MarketCatalog', () {
    final catalog = MarketCatalog.initial;

    test('registers BTCUSDT as the only enabled initial instrument', () {
      expect(catalog.instruments, hasLength(1));
      final instrument = catalog.instrumentById(
        MarketCatalog.btcUsdtSpot.id,
      );

      expect(instrument.symbol, 'BTCUSDT');
      expect(instrument.assetClass, MarketAssetClass.cryptocurrency);
      expect(instrument.type, MarketInstrumentType.spot);
      expect(instrument.venue, 'BINANCE');
      expect(instrument.enabled, isTrue);
      expect(instrument.typeLabel, 'SPOT');
    });

    test('describes Binance market-data capabilities without assuming a license',
        () {
      final source = catalog.sourceById(
        MarketCatalog.binancePublicSpot.id,
      );

      expect(source.providerName, 'Binance');
      expect(source.supports(MarketDataCapability.restHistory), isTrue);
      expect(source.supports(MarketDataCapability.liveCandles), isTrue);
      expect(source.supports(MarketDataCapability.serverClock), isTrue);
      expect(source.licenseStatus, MarketDataLicenseStatus.unverified);
    });

    test('does not silently return an unknown instrument or source', () {
      expect(
        () => catalog.instrumentById('unknown.instrument'),
        throwsStateError,
      );
      expect(
        () => catalog.sourceById('unknown.source'),
        throwsStateError,
      );
    });

    test('rejects duplicate instrument identifiers', () {
      expect(
        () => MarketCatalog(
          instruments: const [
            MarketCatalog.btcUsdtSpot,
            MarketCatalog.btcUsdtSpot,
          ],
          sources: const [MarketCatalog.binancePublicSpot],
        ),
        throwsArgumentError,
      );
    });

    test('rejects duplicate source identifiers', () {
      expect(
        () => MarketCatalog(
          instruments: const [MarketCatalog.btcUsdtSpot],
          sources: const [
            MarketCatalog.binancePublicSpot,
            MarketCatalog.binancePublicSpot,
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects malformed instrument metadata', () {
      expect(
        () => MarketCatalog(
          instruments: const [
            MarketInstrument(
              id: 'bad instrument id',
              symbol: 'btcusdt',
              displayName: '',
              baseAsset: 'BTC',
              quoteAsset: 'USDT',
              assetClass: MarketAssetClass.cryptocurrency,
              type: MarketInstrumentType.spot,
              venue: 'BINANCE',
            ),
          ],
          sources: const [MarketCatalog.binancePublicSpot],
        ),
        throwsFormatException,
      );
    });
  });
}
