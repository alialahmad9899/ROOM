import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/local/sqlite_candle_store.dart';
import '../data/local/storage_budget_guard.dart';
import '../data/market_data/market_quote_repository.dart';
import '../data/research/research_data_sources.dart';
import '../data/research/sqlite_research_store.dart';
import '../domain/market/market_data_source.dart';
import '../features/market_data/market_home_page.dart';
import '../features/research/research_pages.dart';

class OrbitApp extends StatefulWidget {
  const OrbitApp({
    required this.candleStore,
    required this.marketDataSource,
    required this.storageBudgetGuard,
    this.researchStore,
    this.newsSource,
    this.researchStartupError,
    this.quoteRepository,
    super.key,
  });

  final SqliteCandleStore candleStore;
  final MarketDataSource marketDataSource;
  final StorageBudgetGuard storageBudgetGuard;
  final SqliteResearchStore? researchStore;
  final NewsArticleSource? newsSource;
  final String? researchStartupError;
  final MarketQuoteRepository? quoteRepository;

  @override
  State<OrbitApp> createState() => _OrbitAppState();
}

class _OrbitAppState extends State<OrbitApp> {
  int _selectedIndex = 0;

  @override
  void dispose() {
    final quoteRepository = widget.quoteRepository;
    if (quoteRepository != null) unawaited(quoteRepository.dispose());
    final researchStore = widget.researchStore;
    if (researchStore != null) unawaited(researchStore.close());
    final newsSource = widget.newsSource;
    if (newsSource != null) unawaited(newsSource.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF38C6A5);
    final pages = <Widget>[
      MarketHomePage(
        candleStore: widget.candleStore,
        marketDataSource: widget.marketDataSource,
        storageBudgetGuard: widget.storageBudgetGuard,
        quoteRepository: widget.quoteRepository,
      ),
      RealityLabPage(
        candleStore: widget.candleStore,
        marketDataSource: widget.marketDataSource,
      ),
      ResearchCenterPage(
        store: widget.researchStore,
        newsSource: widget.newsSource,
        startupError: widget.researchStartupError,
      ),
      ResearchJournalPage(store: widget.researchStore),
      ResearchStatisticsPage(store: widget.researchStore),
    ];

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
      home: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              label: 'السوق',
            ),
            NavigationDestination(
              icon: Icon(Icons.science_outlined),
              label: 'المختبر',
            ),
            NavigationDestination(
              icon: Icon(Icons.newspaper_rounded),
              label: 'البحث',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_rounded),
              label: 'الدفتر',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              label: 'الإحصائيات',
            ),
          ],
        ),
      ),
    );
  }
}
