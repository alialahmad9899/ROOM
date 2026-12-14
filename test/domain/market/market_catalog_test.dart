import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_ai/domain/market/market_catalog.dart';

void main() {
  group('MarketCatalog', () {
    final catalog = MarketCatalog.initial;

    test('registers BTCUSDT and GCC Brokers instruments without enabling new markets', () {
      expect(catalog.instruments, hasLength(5));

      final bitcoin = catalog.instrumentById(MarketCatalog.btcUsdtSpot.id);
      expect(bitcoin.symbol, 'BTCUSDT');
      expect(bitcoin.assetClass, MarketAssetClass.cryptocurrency);
      expect(bitcoin.type, MarketInstrumentType.spot);
      expect(bitcoin.venue, 'BINANCE');
      expect(bitcoin.enabled, isTrue);

      final expected = <MarketInstrument>[
        MarketCatalog.gccGoldXauUsd,
        MarketCatalog.gccSilverXagUsd,
        MarketCatalog.gccOilUsoil,
        MarketCatalog.gccNasdaqUs100,
      ];
      expect(expected.map((instrument) => instrument.symbol),
          ['XAUUSD', 'XAGUSD', 'USOIL', 'US100']);
      expect(expected.every((instrument) => !instrument.enabled), isTrue);
      expect(expected.every((instrument) => instrument.venue == 'GCCBROKERS'),
          isTrue);
      expect(expected.every((instrument) => instrument.type == MarketInstrumentType.cfd),
          isTrue);
      expect(expected.map((instrument) => instrument.assetClass), [
        MarketAssetClass.metal,
        MarketAssetClass.metal,
        MarketAssetClass.energy,
        MarketAssetClass.marketIndex,
      ]);
    });

    test('describes Binance capabilities without assuming a license', () {
      final source = catalog.sourceById(MarketCatalog.binancePublicSpot.id);
      expect(source.providerName, 'Binance');
      expect(source.supports(MarketDataCapability.restHistory), isTrue);
      expect(source.supports(MarketDataCapability.liveCandles), isTrue);
      expect(source.supports(MarketDataCapability.serverClock), isTrue);
      expect(source.licenseStatus, MarketDataLicenseStatus.unverified);
    });

    test('records GCC Brokers public quotes only as an unverified reference', () {
      final source = catalog.sourceById(
        MarketCatalog.gccBrokersPublicQuotes.id,
      );
      expect(source.providerName, 'GCC Brokers');
      expect(source.supports(MarketDataCapability.liveQuotes), isTrue);
      expect(source.supports(MarketDataCapability.restHistory), isFalse);
      expect(source.supports(MarketDataCapability.liveCandles), isFalse);
      expect(source.licenseStatus, MarketDataLicenseStatus.unverified);
    });

    test('does not silently return an unknown instrument or source', () {
      expect(() => catalog.instrumentById('unknown.instrument'), throwsStateError);
      expect(() => catalog.sourceById('unknown.source'), throwsStateError);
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
