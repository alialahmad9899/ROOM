import 'package:material_ui/material_ui.dart';

import '../data/local/sqlite_candle_store.dart';
import '../data/local/storage_budget_guard.dart';
import '../domain/market/market_data_source.dart';
import '../features/market_data/market_home_page.dart';

class OrbitApp extends StatelessWidget {
  const OrbitApp({
    required this.candleStore,
    required this.marketDataSource,
    required this.storageBudgetGuard,
    super.key,
  });

  final SqliteCandleStore candleStore;
  final MarketDataSource marketDataSource;
  final StorageBudgetGuard storageBudgetGuard;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF38C6A5);

    return MaterialApp(
      title: 'ORBIT AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090E14),
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: const Color(0xFF111923),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF111923),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF202B37)),
          ),
        ),
      ),
      home: MarketHomePage(
        candleStore: candleStore,
        marketDataSource: marketDataSource,
        storageBudgetGuard: storageBudgetGuard,
      ),
    );
  }
}
