import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local/sqlite_candle_store.dart';
import '../../data/research/research_data_sources.dart';
import '../../data/research/sqlite_research_store.dart';
import '../../domain/market/baseline_strategy_engine.dart';
import '../../domain/market/candle.dart';
import '../../domain/market/historical_archive_source.dart';
import '../../domain/market/market_data_source.dart';
import '../../domain/market/market_interval.dart';
import '../../domain/market/point_in_time_replay_runner.dart';
import '../../domain/market/technical_market_analyzer.dart';
import '../../domain/research/research_models.dart';

class ResearchCenterPage extends StatelessWidget {
  const ResearchCenterPage({
    required this.store,
    required this.newsSource,
    this.startupError,
    super.key,
  });

  final SqliteResearchStore? store;
  final NewsArticleSource? newsSource;
  final String? startupError;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('مركز البحث والتعلم'),
            bottom: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(icon: Icon(Icons.newspaper_rounded), text: 'الأخبار'),
                Tab(icon: Icon(Icons.event_note_rounded), text: 'التقويم'),
                Tab(icon: Icon(Icons.school_rounded), text: 'التعلم'),
                Tab(icon: Icon(Icons.backup_rounded), text: 'النسخ'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _NewsTab(
                store: store,
                source: newsSource,
                startupError: startupError,
              ),
              _CalendarTab(store: store),
              _LearningTab(store: store),
              _ResearchBackupTab(store: store),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewsTab extends StatefulWidget {
  const _NewsTab({
    required this.store,
    required this.source,
    this.startupError,
  });

  final SqliteResearchStore? store;
  final NewsArticleSource? source;
  final String? startupError;

  @override
  State<_NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<_NewsTab> {
  final _query = TextEditingController(text: 'Bitcoin OR BTC OR Federal Reserve');
  List<NewsArticleRecord> _articles = [];
  bool _busy = false;
  String? _message;
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final store = widget.store;
    if (store == null) return;
    try {
      final rows = await store.loadLatestNewsArticles(limit: 50);
      if (!mounted) return;
      setState(() {
        _articles = rows;
        _message = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _success = false;
      });
    }
  }

  Future<void> _fetch() async {
    final store = widget.store;
    final source = widget.source;
    if (store == null || source == null || _busy) return;
    if (_query.text.trim().isEmpty) {
      setState(() {
        _message = 'عبارة البحث مطلوبة.';
        _success = false;
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final rows = await source.fetchArticles(
        query: _query.text.trim(),
        limit: 30,
      );
      var inserted = 0;
      for (final article in rows) {
        if (await store.saveNewsArticle(article)) inserted++;
      }
      await _reload();
      if (!mounted) return;
      setState(() {
        _message = 'وصلت ${rows.length} نتيجة، وحُفظ ${inserted} سجل جديد.';
        _success = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _success = false;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store == null) {
      return _UnavailablePanel(
        title: 'قاعدة البحث غير متاحة',
        detail: widget.startupError ?? 'تعذر فتح قاعدة البحث المحلية.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'بحث يدوي في عناوين الأخبار',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _query,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'عبارة البحث',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _busy || widget.source == null ? null : _fetch,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.search_rounded),
          label: Text(_busy ? 'جارٍ البحث...' : 'جلب عناوين جديدة'),
        ),
        if (widget.source == null)
          const _InfoBanner(
            text: 'مصدر GDELT غير مهيأ في هذه الجلسة. لا يتم اختلاق أخبار.',
            success: false,
          ),
        if (_message != null)
          _InfoBanner(text: _message!, success: _success),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'الأخبار المحفوظة',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        if (_articles.isEmpty)
          const _EmptyPanel(
            title: 'لا توجد أخبار محفوظة',
            detail: 'اجلب العناوين يدوياً عند توفر مصدر الأخبار.',
          ),
        for (final article in _articles)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.publisherDomain,
                    style: const TextStyle(
                      color: Color(0xFF8996A4),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'رصد المزود: ' +
                        (article.providerObservedAtUtc?.toIso8601String() ?? 'غير متاح'),
                    style: const TextStyle(
                      color: Color(0xFF8996A4),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    'استلام التطبيق: ' + article.receivedAtUtc.toIso8601String(),
                    style: const TextStyle(
                      color: Color(0xFF8996A4),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    article.url,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Color(0xFF62CDB2),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarTab extends StatelessWidget {
  const _CalendarTab({required this.store});

  final SqliteResearchStore? store;

  @override
  Widget build(BuildContext context) {
    final store = this.store;
    if (store == null) {
      return const _UnavailablePanel(
        title: 'التقويم غير متاح',
        detail: 'قاعدة البحث المحلية غير مهيأة.',
      );
    }
    final now = DateTime.now().toUtc();
    return FutureBuilder<List<EconomicCalendarEventRecord>>(
      future: store.loadCalendarEvents(
        startUtc: now.subtract(const Duration(days: 7)),
        endUtc: now.add(const Duration(days: 30)),
        limit: 200,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _UnavailablePanel(
            title: 'تعذر تحميل التقويم',
            detail: snapshot.error.toString(),
          );
        }
        final events = snapshot.data ?? const <EconomicCalendarEventRecord>[];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _InfoBanner(
              text: 'Trading Economics غير مهيأ حالياً. لا يوجد مفتاح API داخل التطبيق.',
              success: false,
            ),
            const SizedBox(height: 12),
            if (events.isEmpty)
              const _EmptyPanel(
                title: 'لا توجد أحداث محفوظة ضمن هذه الفترة',
                detail: 'لن نختلق أحداثاً أو توقعات اقتصادية.',
              ),
            for (final event in events)
              Card(
                child: ListTile(
                  title: Text(event.eventName),
                  subtitle: Text(
                    event.country +
                        ' • ' +
                        event.category +
                        '\n' +
                        event.scheduledAtUtc.toIso8601String(),
                  ),
                  isThreeLine: true,
                  trailing: Text(event.importance?.toString() ?? '—'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LearningTab extends StatelessWidget {
  const _LearningTab({required this.store});

  final SqliteResearchStore? store;

  @override
  Widget build(BuildContext context) {
    final store = this.store;
    if (store == null) {
      return const _UnavailablePanel(
        title: 'قاعدة التعلم غير متاحة',
        detail: 'تعذر فتح قاعدة البحث المحلية.',
      );
    }
    return FutureBuilder<List<ResearchModelVersionRecord>>(
      future: store.loadModelVersions(limit: 100),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _UnavailablePanel(
            title: 'تعذر تحميل النماذج',
            detail: snapshot.error.toString(),
          );
        }
        final models = snapshot.data ?? const <ResearchModelVersionRecord>[];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _InfoBanner(
              text: 'يُسجل النظام الإصدارات والتقييمات والانجراف للمراجعة. لا يغير النموذج المعتمد تلقائياً.',
              success: true,
            ),
            if (models.isEmpty)
              const _EmptyPanel(
                title: 'لا توجد إصدارات نماذج محفوظة',
                detail: 'ستظهر الإصدارات بعد حفظ تقارير تقييم حقيقية.',
              ),
            for (final model in models)
              Card(
                child: ListTile(
                  title: Text(model.strategyCode),
                  subtitle: Text(
                    model.versionLabel +
                        ' • ' +
                        model.createdAtUtc.toIso8601String(),
                  ),
                  trailing: Text(
                    _roleLabel(model.role),
                    style: const TextStyle(
                      color: Color(0xFF8FD9C4),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _roleLabel(ResearchModelRole role) => switch (role) {
        ResearchModelRole.candidate => 'Candidate',
        ResearchModelRole.challenger => 'Challenger',
        ResearchModelRole.champion => 'Champion',
        ResearchModelRole.underReview => 'Under review',
        ResearchModelRole.retired => 'Retired',
      };
}

class _ResearchBackupTab extends StatefulWidget {
  const _ResearchBackupTab({required this.store});

  final SqliteResearchStore? store;

  @override
  State<_ResearchBackupTab> createState() => _ResearchBackupTabState();
}

class _ResearchBackupTabState extends State<_ResearchBackupTab> {
  final _json = TextEditingController();
  bool _busy = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _json.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final store = widget.store;
    if (store == null || _busy) return;
    setState(() => _busy = true);
    try {
      final result = await store.exportBackupJson();
      if (!mounted) return;
      setState(() {
        _json.text = result;
        _message = 'تم إنشاء نسخة احتياطية لقاعدة البحث.';
        _success = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _success = false;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final store = widget.store;
    if (store == null || _busy || _json.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final report = await store.importBackupJson(_json.text);
      if (!mounted) return;
      setState(() {
        _message = 'تم دمج ' +
            report.importedRecords.toString() +
            ' سجلاً؛ وبقي ' +
            report.unchangedRecords.toString() +
            ' دون تغيير.';
        _success = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.toString();
        _success = false;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _json.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ نص النسخة الاحتياطية.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store == null) {
      return const _UnavailablePanel(
        title: 'النسخ الاحتياطي غير متاح',
        detail: 'قاعدة البحث المحلية غير مهيأة.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'نسخة قاعدة البحث والأخبار والتعلم',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'هذه النسخة منفصلة عن أرشيف شموع السوق. انسخ نص JSON واحفظه في ملف خارجي.',
          style: TextStyle(color: Color(0xFF8996A4), height: 1.5),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('إنشاء نسخة'),
            ),
            OutlinedButton.icon(
              onPressed: _busy || _json.text.isEmpty ? null : _copy,
              icon: const Icon(Icons.copy_rounded),
              label: const Text('نسخ النص'),
            ),
            OutlinedButton.icon(
              onPressed: _busy || _json.text.isEmpty ? null : _restore,
              icon: const Icon(Icons.restore_rounded),
              label: const Text('استعادة'),
            ),
          ],
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_message != null)
          _InfoBanner(text: _message!, success: _success),
        const SizedBox(height: 12),
        TextField(
          controller: _json,
          minLines: 8,
          maxLines: 16,
          decoration: const InputDecoration(
            labelText: 'نص نسخة البحث الاحتياطية JSON',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

class ResearchJournalPage extends StatefulWidget {
  const ResearchJournalPage({required this.store, super.key});

  final SqliteResearchStore? store;

  @override
  State<ResearchJournalPage> createState() => _ResearchJournalPageState();
}

class _ResearchJournalPageState extends State<ResearchJournalPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  ResearchJournalEntryKind _kind = ResearchJournalEntryKind.note;
  List<ResearchJournalEntry> _entries = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final store = widget.store;
    if (store == null) return;
    try {
      final rows = await store.loadJournalEntries(limit: 100);
      if (!mounted) return;
      setState(() {
        _entries = rows;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _save() async {
    final store = widget.store;
    if (store == null || _busy) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'عنوان السجل مطلوب.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final now = DateTime.now().toUtc();
      await store.saveJournalEntry(
        ResearchJournalEntry(
          entryId: 'journal-' + now.microsecondsSinceEpoch.toString(),
          kind: _kind,
          createdAtUtc: now,
          title: _title.text.trim(),
          body: _body.text.trim(),
        ),
      );
      _title.clear();
      _body.clear();
      await _reload();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store == null) {
      return const _UnavailablePanel(
        title: 'دفتر البحث غير متاح',
        detail: 'قاعدة البحث المحلية غير مهيأة.',
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'دفتر الملاحظات والتجارب',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<ResearchJournalEntryKind>(
            initialValue: _kind,
            decoration: const InputDecoration(
              labelText: 'نوع السجل',
              border: OutlineInputBorder(),
            ),
            items: ResearchJournalEntryKind.values
                .map(
                  (kind) => DropdownMenuItem(
                    value: kind,
                    child: Text(_journalLabel(kind)),
                  ),
                )
                .toList(growable: false),
            onChanged: _busy ? null : (value) => setState(() => _kind = value!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'العنوان',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _body,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'التفاصيل',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_busy ? 'جارٍ الحفظ...' : 'حفظ السجل'),
          ),
          if (_error != null) _InfoBanner(text: _error!, success: false),
          const SizedBox(height: 18),
          const Text(
            'السجلات الأخيرة',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          if (_entries.isEmpty)
            const _EmptyPanel(
              title: 'الدفتر فارغ',
              detail: 'يمكنك توثيق تجربة أو نتيجة أو صفقة سجلتها بنفسك.',
            ),
          for (final entry in _entries)
            Card(
              child: ListTile(
                title: Text(entry.title),
                subtitle: Text(
                  _journalLabel(entry.kind) +
                      ' • ' +
                      entry.createdAtUtc.toIso8601String() +
                      (entry.body.isEmpty ? '' : '\n' + entry.body),
                ),
                isThreeLine: entry.body.isNotEmpty,
              ),
            ),
        ],
      ),
    );
  }

  String _journalLabel(ResearchJournalEntryKind kind) => switch (kind) {
        ResearchJournalEntryKind.note => 'ملاحظة',
        ResearchJournalEntryKind.recommendation => 'توصية مسجلة',
        ResearchJournalEntryKind.outcome => 'نتيجة',
        ResearchJournalEntryKind.experiment => 'تجربة',
        ResearchJournalEntryKind.userTrade => 'صفقة المستخدم',
      };
}

class ResearchStatisticsPage extends StatelessWidget {
  const ResearchStatisticsPage({required this.store, super.key});

  final SqliteResearchStore? store;

  @override
  Widget build(BuildContext context) {
    final store = this.store;
    if (store == null) {
      return const _UnavailablePanel(
        title: 'الإحصائيات غير متاحة',
        detail: 'قاعدة البحث المحلية غير مهيأة.',
      );
    }
    return FutureBuilder<Map<String, int>>(
      future: _loadCounts(store),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _UnavailablePanel(
            title: 'تعذر تحميل الإحصائيات',
            detail: snapshot.error.toString(),
          );
        }
        final values = snapshot.data ?? const <String, int>{};
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _InfoBanner(
              text: 'هذه أعداد السجلات المحفوظة فقط. لا توجد نسبة نجاح أو أرباح معتمدة بعد.',
              success: false,
            ),
            const SizedBox(height: 12),
            for (final entry in values.entries)
              Card(
                child: ListTile(
                  title: Text(entry.key),
                  trailing: Text(
                    entry.value.toString(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<Map<String, int>> _loadCounts(SqliteResearchStore store) async {
    final news = await store.countNewsArticles();
    final calendar = await store.countCalendarEvents();
    final journal = await store.countJournalEntries();
    final reactions = await store.countMarketReactions();
    final evaluations = await store.countResearchEvaluations();
    final drift = await store.countDriftObservations();
    final models = await store.loadModelVersions(limit: 1000);
    return {
      'الأخبار': news,
      'أحداث التقويم': calendar,
      'تفاعلات السوق': reactions,
      'سجلات الدفتر': journal,
      'إصدارات النماذج': models.length,
      'تقييمات النماذج': evaluations,
      'ملاحظات الانجراف': drift,
    };
  }
}

class RealityLabPage extends StatefulWidget {
  const RealityLabPage({
    required this.candleStore,
    required this.marketDataSource,
    super.key,
  });

  final SqliteCandleStore candleStore;
  final MarketDataSource marketDataSource;

  @override
  State<RealityLabPage> createState() => _RealityLabPageState();
}

class _RealityLabPageState extends State<RealityLabPage> {
  Map<MarketInterval, int> _counts = {};
  bool _busy = false;
  String? _message;
  String? _error;
  _ReplaySummary? _summary;

  String get _symbol => widget.marketDataSource.instrument.symbol;
  String get _instrumentId => widget.marketDataSource.instrument.id;
  String get _sourceId => widget.marketDataSource.descriptor.id;

  @override
  void initState() {
    super.initState();
    _refreshCounts();
  }

  Future<void> _refreshCounts() async {
    try {
      final snapshot = await widget.candleStore.storageSnapshot(
        symbol: _symbol,
        instrumentId: _instrumentId,
        sourceId: _sourceId,
      );
      if (!mounted) return;
      setState(() => _counts = snapshot.candleCountsByInterval);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _fetchOlderBatch() async {
    final source = widget.marketDataSource;
    if (source is! HistoricalArchiveSource) {
      setState(() => _error = 'مصدر السوق الحالي لا يدعم التوسعة التاريخية.');
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _message = 'جارٍ جلب شموع أقدم مع احترام حد الصفحات ومساحة الهاتف...';
      _summary = null;
    });
    try {
      final result = <String>[];
      for (final interval in MarketInterval.values) {
        final oldest = await widget.candleStore.oldestCandles(
          symbol: _symbol,
          instrumentId: _instrumentId,
          sourceId: _sourceId,
          interval: interval,
          limit: 1,
        );
        if (oldest.isEmpty) {
          result.add(interval.exchangeCode + ': لا توجد شموع محلية.');
          continue;
        }
        final batches = interval == MarketInterval.fifteenMinutes ? 3 : 1;
        var added = 0;
        var done = false;
        for (var batch = 0; batch < batches && !done; batch++) {
          final currentOldest = await widget.candleStore.oldestCandles(
            symbol: _symbol,
            instrumentId: _instrumentId,
            sourceId: _sourceId,
            interval: interval,
            limit: 1,
          );
          if (currentOldest.isEmpty) break;
          final report = await source.fetchOlderCandles(
            interval: interval,
            beforeOpenTimeMs: currentOldest.first.openTimeMs,
            pageSize: 1000,
            maxPages: 10,
          );
          added += report.candlesDownloaded;
          done = report.reachedBeginning || report.stoppedForStorage ||
              report.candlesDownloaded == 0;
        }
        result.add(interval.exchangeCode + ': ' + added.toString() + ' شمعة أقدم.');
      }
      await _refreshCounts();
      if (!mounted) return;
      setState(() => _message = result.join('\n'));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<List<Candle>> _loadHistory(
    MarketInterval interval, {
    required int maxCandles,
  }) async {
    final latest = await widget.candleStore.latestCandles(
      symbol: _symbol,
      instrumentId: _instrumentId,
      sourceId: _sourceId,
      interval: interval,
      limit: 1,
    );
    final oldest = await widget.candleStore.oldestCandles(
      symbol: _symbol,
      instrumentId: _instrumentId,
      sourceId: _sourceId,
      interval: interval,
      limit: 1,
    );
    if (latest.isEmpty || oldest.isEmpty) return const [];
    var cursor = oldest.first.openTimeMs;
    final end = latest.first.openTimeMs;
    final values = <Candle>[];
    while (cursor <= end && values.length < maxCandles) {
      final requested = (maxCandles - values.length) > 1000
          ? 1000
          : maxCandles - values.length;
      final rows = await widget.candleStore.candlesBetween(
        symbol: _symbol,
        instrumentId: _instrumentId,
        sourceId: _sourceId,
        interval: interval,
        fromOpenTimeMs: cursor,
        toOpenTimeMs: end,
        limit: requested,
      );
      if (rows.isEmpty) break;
      values.addAll(rows.where((candle) => candle.isClosed));
      final next = rows.last.openTimeMs + 1;
      if (next <= cursor || rows.length < requested) break;
      cursor = next;
    }
    return List.unmodifiable(values);
  }

  Future<void> _runReplay() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _message = 'جارٍ بناء الفترة المشتركة وإعادة تشغيل التحليل...';
      _summary = null;
    });
    try {
      const caps = <MarketInterval, int>{
        MarketInterval.fifteenMinutes: 23000,
        MarketInterval.oneHour: 6000,
        MarketInterval.fourHours: 1400,
        MarketInterval.oneDay: 250,
      };
      final history = <MarketInterval, List<Candle>>{};
      for (final interval in MarketInterval.values) {
        history[interval] = await _loadHistory(
          interval,
          maxCandles: caps[interval]!,
        );
      }
      if (history.values.any((rows) => rows.isEmpty)) {
        throw StateError('الأرشيف لا يحتوي على شموع في جميع الفواصل.');
      }
      final overlapStart = history.values
          .map((rows) => rows.first.openTimeMs)
          .reduce((a, b) => a > b ? a : b);
      final overlapEnd = history.values
          .map((rows) => rows.last.closeTimeMs)
          .reduce((a, b) => a < b ? a : b);
      final eligible = <MarketInterval, List<Candle>>{};
      for (final interval in MarketInterval.values) {
        eligible[interval] = history[interval]!
            .where(
              (candle) => candle.openTimeMs >= overlapStart &&
                  candle.closeTimeMs <= overlapEnd,
            )
            .toList(growable: false);
      }
      final shortIntervals = eligible.entries
          .where((entry) => entry.value.length < 220)
          .toList(growable: false);
      if (shortIntervals.isNotEmpty) {
        final detail = shortIntervals
            .map((entry) => entry.key.exchangeCode + ': ' + entry.value.length.toString())
            .join('، ');
        throw StateError('لا توجد 220 شمعة على الأقل في الفترة المشتركة لكل إطار. المتوفر: ' + detail);
      }

      var firstReady = DateTime.fromMillisecondsSinceEpoch(overlapStart, isUtc: true);
      for (final interval in MarketInterval.values) {
        final readyAt = eligible[interval]![219].closeTimeUtc;
        if (readyAt.isAfter(firstReady)) firstReady = readyAt;
      }
      const availabilityDelay = Duration(seconds: 1);
      final decisionTimes = eligible[MarketInterval.fourHours]!
          .where((candle) => candle.closeTimeUtc.isAfter(firstReady))
          .map((candle) => candle.closeTimeUtc.add(availabilityDelay + const Duration(milliseconds: 1)))
          .toList(growable: false);
      if (decisionTimes.isEmpty) {
        throw StateError('لا توجد نقاط قرار بعد اكتمال التاريخ الأدنى.');
      }
      final runner = PointInTimeReplayRunner(
        technicalAnalyzer: TechnicalMarketAnalyzer(
          readinessPolicy: TechnicalMarketAnalyzer.conservativeReadinessPolicy(),
        ),
        strategyEngine: BaselineStrategyEngine(),
        maximumDecisionPoints: 2000,
      );
      final decisions = runner
          .run(
            instrumentId: _instrumentId,
            sourceId: _sourceId,
            candlesByInterval: eligible,
            decisionTimesUtc: decisionTimes,
            availabilityDelay: availabilityDelay,
            clockSynchronized: true,
          )
          .toList(growable: false);
      final candidates = decisions.fold<int>(
        0,
        (sum, decision) => sum + decision.candidateCount,
      );
      final candidateFrames = decisions.where((decision) => decision.candidateCount > 0).length;
      if (!mounted) return;
      setState(() {
        _summary = _ReplaySummary(
          decisions: decisions.length,
          candidates: candidates,
          candidateFrames: candidateFrames,
          startUtc: firstReady,
          endUtc: DateTime.fromMillisecondsSinceEpoch(overlapEnd, isUtc: true),
          counts: {for (final entry in eligible.entries) entry.key: entry.value.length},
        );
        _message = 'اكتملت إعادة تشغيل التحليل البحثي. هذه ليست محاكاة أرباح أو توصيات تداول معتمدة.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
      unawaited(_refreshCounts());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'مختبر الاختبارات التاريخية',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'يوسّع أرشيف الشموع ثم يعيد تشغيل التحليل وفق وقت كل قرار. يجب أن تتوفر فترة زمنية مشتركة بين الأطر الأربعة قبل قبول النتيجة.',
            style: TextStyle(color: Color(0xFF8996A4), height: 1.55),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Text(
                    _symbol + ' • ' + widget.marketDataSource.descriptor.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  for (final interval in MarketInterval.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(interval.exchangeCode)),
                          Text((_counts[interval] ?? 0).toString() + ' شمعة'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy ? null : _fetchOlderBatch,
            icon: const Icon(Icons.history_rounded),
            label: const Text('جلب دفعة أقدم من السوق'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _runReplay,
            icon: const Icon(Icons.science_outlined),
            label: const Text('تشغيل إعادة التحليل التاريخي'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_message != null) _InfoBanner(text: _message!, success: true),
          if (_error != null) _InfoBanner(text: _error!, success: false),
          if (_summary != null) ...[
            const Text(
              'ملخص إعادة التشغيل',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            _MetricRow('نقاط القرار', _summary!.decisions.toString()),
            _MetricRow('إجمالي المرشحات', _summary!.candidates.toString()),
            _MetricRow('نقاط بها مرشحات', _summary!.candidateFrames.toString()),
            _MetricRow('بداية الفترة', _summary!.startUtc.toIso8601String()),
            _MetricRow('نهاية الفترة', _summary!.endUtc.toIso8601String()),
            for (final entry in _summary!.counts.entries)
              _MetricRow(entry.key.exchangeCode, entry.value.toString()),
          ],
          const SizedBox(height: 12),
          const _InfoBanner(
            text: 'هذه إعادة تشغيل للتحليل والمرشحات فقط. لم تُحسب أرباح أو نسبة نجاح؛ ما زال نموذج تنفيذ واقعي برسوم وسبريد وانزلاق خاص بكل سوق مطلوباً.',
            success: false,
          ),
        ],
      ),
    );
  }
}

class _ReplaySummary {
  const _ReplaySummary({
    required this.decisions,
    required this.candidates,
    required this.candidateFrames,
    required this.startUtc,
    required this.endUtc,
    required this.counts,
  });

  final int decisions;
  final int candidates;
  final int candidateFrames;
  final DateTime startUtc;
  final DateTime endUtc;
  final Map<MarketInterval, int> counts;
}

class _MetricRow extends StatelessWidget {
  const _MetricRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Color(0xFF8996A4))),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline_rounded, size: 38, color: Color(0xFFE0B879)),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8996A4), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 32, color: Color(0xFF8996A4)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8996A4), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text, required this.success});
  final String text;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? const Color(0xFF55D7B7) : const Color(0xFFE0B879);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11, height: 1.5),
      ),
    );
  }
}
