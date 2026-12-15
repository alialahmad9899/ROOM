/// Canonical market and provider metadata used by all market-data adapters.
///
/// Provider licensing is deliberately explicit. A public endpoint is not
/// automatically approved for redistribution or display in a published app.
enum MarketAssetClass {
  cryptocurrency,
  forex,
  metal,
  energy,
  marketIndex,
}

enum MarketInstrumentType {
  spot,
  cashIndex,
  future,
  cfd,
}

enum MarketDataCapability {
  restHistory,
  liveCandles,
  liveQuotes,
  serverClock,
}

enum MarketDataLicenseStatus {
  unverified,
  personalUseApproved,
  displayApproved,
  restricted,
}

class MarketInstrument {
  const MarketInstrument({
    required this.id,
    required this.symbol,
    required this.displayName,
    required this.baseAsset,
    required this.quoteAsset,
    required this.assetClass,
    required this.type,
    required this.venue,
    this.enabled = false,
  });

  /// Stable internal identifier; it is not an exchange ticker.
  final String id;

  /// Symbol used by the selected venue adapter, for example BTCUSDT.
  final String symbol;
  final String displayName;
  final String baseAsset;
  final String quoteAsset;
  final MarketAssetClass assetClass;
  final MarketInstrumentType type;
  final String venue;
  final bool enabled;

  String get typeLabel => switch (type) {
        MarketInstrumentType.spot => 'SPOT',
        MarketInstrumentType.cashIndex => 'CASH INDEX',
        MarketInstrumentType.future => 'FUTURE',
        MarketInstrumentType.cfd => 'CFD',
      };

  void validate() {
    if (!_isIdentifier(id) ||
        symbol.trim().isEmpty ||
        displayName.trim().isEmpty ||
        baseAsset.trim().isEmpty ||
        quoteAsset.trim().isEmpty ||
        venue.trim().isEmpty) {
      throw const FormatException('Incomplete market instrument metadata.');
    }
    if (symbol != symbol.toUpperCase() ||
        baseAsset != baseAsset.toUpperCase() ||
        quoteAsset != quoteAsset.toUpperCase() ||
        venue != venue.toUpperCase()) {
      throw const FormatException(
        'Instrument symbol, assets and venue must be normalized uppercase.',
      );
    }
    if (baseAsset == quoteAsset) {
      throw const FormatException(
        'Instrument base and quote assets must be different.',
      );
    }
  }
}

class MarketSourceDescriptor {
  const MarketSourceDescriptor({
    required this.id,
    required this.displayName,
    required this.providerName,
    required this.capabilities,
    required this.licenseStatus,
  });

  final String id;
  final String displayName;
  final String providerName;
  final Set<MarketDataCapability> capabilities;
  final MarketDataLicenseStatus licenseStatus;

  bool supports(MarketDataCapability capability) =>
      capabilities.contains(capability);

  void validate() {
    if (!_isIdentifier(id) ||
        displayName.trim().isEmpty ||
        providerName.trim().isEmpty ||
        capabilities.isEmpty) {
      throw const FormatException('Incomplete market source metadata.');
    }
  }
}

class MarketCatalog {
  MarketCatalog({
    required Iterable<MarketInstrument> instruments,
    required Iterable<MarketSourceDescriptor> sources,
  })  : instruments = List.unmodifiable(instruments),
        sources = List.unmodifiable(sources) {
    final instrumentIds = <String>{};
    for (final instrument in this.instruments) {
      instrument.validate();
      if (!instrumentIds.add(instrument.id)) {
        throw ArgumentError('Duplicate instrument id: ${instrument.id}');
      }
    }

    final sourceIds = <String>{};
    for (final source in this.sources) {
      source.validate();
      if (!sourceIds.add(source.id)) {
        throw ArgumentError('Duplicate market source id: ${source.id}');
      }
    }
  }

  static const btcUsdtSpot = MarketInstrument(
    id: 'crypto.spot.binance.BTC.USDT',
    symbol: 'BTCUSDT',
    displayName: 'Bitcoin / Tether',
    baseAsset: 'BTC',
    quoteAsset: 'USDT',
    assetClass: MarketAssetClass.cryptocurrency,
    type: MarketInstrumentType.spot,
    venue: 'BINANCE',
    enabled: true,
  );

  static const binancePublicSpot = MarketSourceDescriptor(
    id: 'binance_spot_public',
    displayName: 'Binance Spot — Public Market Data',
    providerName: 'Binance',
    capabilities: {
      MarketDataCapability.restHistory,
      MarketDataCapability.liveCandles,
      MarketDataCapability.serverClock,
    },
    // This status must not be upgraded without a separate license review.
    licenseStatus: MarketDataLicenseStatus.unverified,
  );


  /// GCC Brokers MT5 symbols verified from its published instrument pages.
  /// They remain disabled until a matching account-tier feed is integrated.
  static const gccGoldXauUsd = MarketInstrument(
    id: 'metal.cfd.gcc_brokers.XAU.USD',
    symbol: 'XAUUSD',
    displayName: 'Gold / US Dollar (Spot CFD)',
    baseAsset: 'XAU',
    quoteAsset: 'USD',
    assetClass: MarketAssetClass.metal,
    type: MarketInstrumentType.cfd,
    venue: 'GCCBROKERS',
  );

  static const gccSilverXagUsd = MarketInstrument(
    id: 'metal.cfd.gcc_brokers.XAG.USD',
    symbol: 'XAGUSD',
    displayName: 'Silver / US Dollar (Spot CFD)',
    baseAsset: 'XAG',
    quoteAsset: 'USD',
    assetClass: MarketAssetClass.metal,
    type: MarketInstrumentType.cfd,
    venue: 'GCCBROKERS',
  );

  static const gccOilUsoil = MarketInstrument(
    id: 'energy.cfd.gcc_brokers.USOIL',
    symbol: 'USOIL',
    displayName: 'WTI Crude Oil (Spot CFD)',
    baseAsset: 'WTI',
    quoteAsset: 'USD',
    assetClass: MarketAssetClass.energy,
    type: MarketInstrumentType.cfd,
    venue: 'GCCBROKERS',
  );

  static const gccNasdaqUs100 = MarketInstrument(
    id: 'index.cfd.gcc_brokers.US100',
    symbol: 'US100',
    displayName: 'US Tech 100 Cash Index CFD',
    baseAsset: 'US100',
    quoteAsset: 'USD',
    assetClass: MarketAssetClass.marketIndex,
    type: MarketInstrumentType.cfd,
    venue: 'GCCBROKERS',
  );

  /// Public GCC Brokers pages stream Standard-account quotes from MT5.
  /// This is a reference source only; account-tier equivalence and permission
  /// for app ingestion are not yet verified.
  static const gccBrokersPublicQuotes = MarketSourceDescriptor(
    id: 'gcc_brokers_mcp_standard_quotes',
    displayName: 'GCC Brokers Official MCP — Standard account quotes (reference)',
    providerName: 'GCC Brokers',
    capabilities: {MarketDataCapability.liveQuotes},
    licenseStatus: MarketDataLicenseStatus.unverified,
  );

  static final initial = MarketCatalog(
    instruments: const [
      btcUsdtSpot,
      gccGoldXauUsd,
      gccSilverXagUsd,
      gccOilUsoil,
      gccNasdaqUs100,
    ],
    sources: const [binancePublicSpot, gccBrokersPublicQuotes],
  );

  final List<MarketInstrument> instruments;
  final List<MarketSourceDescriptor> sources;

  MarketInstrument instrumentById(String id) {
    for (final instrument in instruments) {
      if (instrument.id == id) return instrument;
    }
    throw StateError('Unknown market instrument: $id');
  }

  MarketSourceDescriptor sourceById(String id) {
    for (final source in sources) {
      if (source.id == id) return source;
    }
    throw StateError('Unknown market data source: $id');
  }
}

bool _isIdentifier(String value) =>
    RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]*$').hasMatch(value);
