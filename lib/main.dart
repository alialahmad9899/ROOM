import 'package:material_ui/material_ui.dart';

import 'app/orbit_app.dart';
import 'data/local/android_storage_capacity_reader.dart';
import 'data/local/sqlite_candle_store.dart';
import 'data/local/storage_budget_guard.dart';
import 'data/market_data/binance_market_data_source.dart';
import 'data/market_data/gcc_brokers_mcp_quote_source.dart';
import 'data/market_data/market_quote_repository.dart';
import 'data/research/research_data_sources.dart';
import 'data/research/sqlite_research_store.dart';
import 'domain/market/market_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final candleStore = await SqliteCandleStore.open();
    final storageBudgetGuard = StorageBudgetGuard(
      capacityProvider: const AndroidStorageCapacityReader(),
    );
    const instrument = MarketCatalog.btcUsdtSpot;
    const sourceDescriptor = MarketCatalog.binancePublicSpot;
    final resumeCursors = await candleStore.loadResumeCursors(
      symbol: instrument.symbol,
      instrumentId: instrument.id,
      sourceId: sourceDescriptor.id,
    );
    final schemaVersion = await candleStore.schemaVersion;
    if (schemaVersion != 7) {
      throw StateError(
        'Unsupported local database schema version: $schemaVersion.',
      );
    }
    final quoteRepository = MarketQuoteRepository(
      store: candleStore,
      source: GccBrokersMcpQuoteSource(),
    );
    final marketDataSource = BinanceMarketDataSource(
      instrument: instrument,
      descriptor: sourceDescriptor,
      resumeFromOpenTimeMs: resumeCursors,
      persistHistoricalPage: candleStore.upsertHistoricalPage,
      canGrowArchive: storageBudgetGuard.canGrowArchive,
    );
    SqliteResearchStore? researchStore;
    GdeltDocNewsSource? newsSource;
    String? researchStartupError;
    try {
      researchStore = await SqliteResearchStore.open();
    } catch (error) {
      researchStartupError = error.toString();
    }
    try {
      newsSource = GdeltDocNewsSource();
    } catch (error) {
      researchStartupError = researchStartupError == null
          ? error.toString()
          : '${researchStartupError}\n$error';
    }

    debugPrint(
      'ORBIT_AI_STARTUP_READY: sqlite_version=$schemaVersion; resume state loaded',
    );
    runApp(
      OrbitApp(
        candleStore: candleStore,
        marketDataSource: marketDataSource,
        storageBudgetGuard: storageBudgetGuard,
        researchStore: researchStore,
        newsSource: newsSource,
        researchStartupError: researchStartupError,
        quoteRepository: quoteRepository,
      ),
    );
  } catch (error, stackTrace) {
    debugPrint('ORBIT_AI_STARTUP_FAILURE: $error');
    debugPrint(stackTrace.toString());
    runApp(OrbitStartupFailure(error: error));
  }
}

class OrbitStartupFailure extends StatelessWidget {
  const OrbitStartupFailure({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ORBIT AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF38C6A5),
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storage_rounded, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'تعذّر تشغيل قاعدة البيانات المحلية',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
