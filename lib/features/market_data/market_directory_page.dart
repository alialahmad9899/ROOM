import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/market_data/market_quote_repository.dart';
import '../../domain/market/market_catalog.dart';
import '../../domain/market/market_quote.dart';

class MarketDirectoryPage extends StatelessWidget {
  const MarketDirectoryPage({
    required this.activeInstrumentId,
    required this.activeSourceName,
    this.quoteRepository,
    super.key,
  });

  final String activeInstrumentId;
  final String activeSourceName;
  final MarketQuoteRepository? quoteRepository;

  @override
  Widget build(BuildContext context) {
    final catalog = MarketCatalog.initial;
    final active = catalog.instrumentById(activeInstrumentId);
    final marketGroups = <MarketAssetClass, List<MarketInstrument>>{
      for (final assetClass in MarketAssetClass.values)
        assetClass: catalog.instruments
            .where((instrument) => instrument.assetClass == assetClass)
            .toList(growable: false),
    };

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الأسواق ومصادر البيانات')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _activeMarketCard(active),
            const SizedBox(height: 20),
            const Text(
              'الأسواق المسجلة',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'لا يعرض ORBIT تحليلاً فنياً لسوق قبل توصيل شموع OHLC والتحقق من سلامتها.',
              style: TextStyle(color: Color(0xFF8996A4), height: 1.5),
            ),
            const SizedBox(height: 18),
            for (final entry in marketGroups.entries)
              if (entry.value.isNotEmpty) ...[
                _groupTitle(_assetClassLabel(entry.key)),
                const SizedBox(height: 8),
                for (final instrument in entry.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: _instrumentCard(context, instrument),
                  ),
                const SizedBox(height: 8),
              ],
            if (quoteRepository != null) ...[
              const SizedBox(height: 8),
              _GccQuotePanel(repository: quoteRepository!),
            ],
            const SizedBox(height: 8),
            _sourceNotice(),
          ],
        ),
      ),
    );
  }

  Widget _activeMarketCard(MarketInstrument instrument) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF173D3A), Color(0xFF12242A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(color: const Color(0xFF28635A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.wifi_tethering_rounded, color: Color(0xFF55D7B7)),
              SizedBox(width: 8),
              Text(
                'السوق المفعّل للتحليل حالياً',
                style: TextStyle(color: Color(0xFFA8D8CE), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            instrument.displayName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            instrument.symbol,
            style: const TextStyle(
              color: Color(0xFFB4C4D0),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'المصدر الحالي: $activeSourceName',
            style: const TextStyle(color: Color(0xFFB4C4D0), fontSize: 12),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF55D7B7), size: 16),
              SizedBox(width: 6),
              Text(
                'شموع OHLC والتحليل مفعّلان',
                style: TextStyle(
                  color: Color(0xFF55D7B7),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _groupTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF9BA8B4),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _instrumentCard(BuildContext context, MarketInstrument instrument) {
    final enabled = instrument.enabled;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: enabled
              ? const Color(0xFF173D3A)
              : const Color(0xFF202A34),
          child: Icon(
            _assetIcon(instrument.assetClass),
            color: enabled
                ? const Color(0xFF55D7B7)
                : const Color(0xFF8794A0),
          ),
        ),
        title: Text(
          instrument.displayName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${instrument.symbol}  •  ${instrument.typeLabel}',
            style: const TextStyle(color: Color(0xFF8996A4), fontSize: 11),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              enabled ? 'مفعّل' : 'قيد ربط الشموع',
              style: TextStyle(
                color: enabled
                    ? const Color(0xFF55D7B7)
                    : const Color(0xFFE0B879),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              enabled ? 'تحليل فني' : 'سعر مرجعي فقط',
              style: const TextStyle(color: Color(0xFF778593), fontSize: 9),
            ),
          ],
        ),
        onTap: enabled
            ? () => Navigator.of(context).pop()
            : () => _showPendingMarket(context, instrument),
      ),
    );
  }

  Widget _sourceNotice() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'حدود مصدر GCC Brokers',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 7),
            Text(
              'خادم GCC Brokers الرسمي يوفّر أداة أسعار Bid/Ask من حساب Standard. لا يثبت ذلك أن السعر مطابق لحسابك الشخصي إذا كان Pro أو Zero، ولا يوفّر هذا المسار شموع OHLC تاريخية. لذلك تبقى أدوات GCC مرجعاً سعرياً فقط حتى يتوفر مصدر شموع مخوّل.',
              style: TextStyle(
                color: Color(0xFF8996A4),
                fontSize: 11,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPendingMarket(
    BuildContext context,
    MarketInstrument instrument,
  ) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(instrument.displayName),
        content: Text(
          'الرمز ${instrument.symbol} مسجل، وقد يظهر له سعر مرجعي من GCC Standard. لا يمكن تفعيل التحليل متعدد الأطر قبل توفر شموع OHLC مطابقة ومصرح بها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  String _assetClassLabel(MarketAssetClass value) => switch (value) {
        MarketAssetClass.cryptocurrency => 'العملات الرقمية',
        MarketAssetClass.forex => 'الفوركس',
        MarketAssetClass.metal => 'المعادن',
        MarketAssetClass.energy => 'الطاقة',
        MarketAssetClass.marketIndex => 'المؤشرات',
      };

  IconData _assetIcon(MarketAssetClass value) => switch (value) {
        MarketAssetClass.cryptocurrency => Icons.currency_bitcoin,
        MarketAssetClass.forex => Icons.currency_exchange_rounded,
        MarketAssetClass.metal => Icons.diamond_outlined,
        MarketAssetClass.energy => Icons.local_gas_station_rounded,
        MarketAssetClass.marketIndex => Icons.show_chart_rounded,
      };
}

class _GccQuotePanel extends StatefulWidget {
  const _GccQuotePanel({required this.repository});

  final MarketQuoteRepository repository;

  @override
  State<_GccQuotePanel> createState() => _GccQuotePanelState();
}

class _GccQuotePanelState extends State<_GccQuotePanel> {
  static const _instruments = <MarketInstrument>[
    MarketCatalog.gccGoldXauUsd,
    MarketCatalog.gccSilverXagUsd,
    MarketCatalog.gccOilUsoil,
    MarketCatalog.gccNasdaqUs100,
  ];

  Map<String, MarketQuote> _quotes = {};
  bool _busy = false;
  String? _error;
  DateTime? _lastRefreshUtc;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCache());
  }

  Future<void> _loadCache() async {
    try {
      final rows = await widget.repository.loadLatest(_instruments);
      if (!mounted) return;
      setState(() {
        _quotes = {for (final quote in rows) quote.instrumentId: quote};
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final rows = await widget.repository.refresh(_instruments);
      if (!mounted) return;
      setState(() {
        _quotes = {for (final quote in rows) quote.instrumentId: quote};
        _lastRefreshUtc = DateTime.now().toUtc();
      });
      if (rows.length != _instruments.length && mounted) {
        setState(() {
          _error = 'أعاد المصدر ${rows.length} من أصل ${_instruments.length} أسعار مطلوبة. لم تُختلق أسعار للأسواق المفقودة.';
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      await _loadCache();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _price(double value) => value.toString();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'أسعار GCC Brokers المرجعية',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            const Text(
              'من خادم GCC الرسمي — حساب Standard فقط؛ ليست ضماناً لمطابقة تسعير حسابك الشخصي.',
              style: TextStyle(
                color: Color(0xFFE0B879),
                fontSize: 11,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _refresh,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: Text(_busy ? 'جارٍ تحديث الأسعار...' : 'تحديث أسعار GCC'),
            ),
            if (_lastRefreshUtc != null)
              Text(
                'آخر تحديث للتطبيق: ${_lastRefreshUtc!.toIso8601String()}',
                style: const TextStyle(
                  color: Color(0xFF8996A4),
                  fontSize: 9,
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFE0B879), fontSize: 10),
                ),
              ),
            const Divider(height: 20),
            for (final instrument in _instruments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: _quoteRow(instrument),
              ),
          ],
        ),
      ),
    );
  }

  Widget _quoteRow(MarketInstrument instrument) {
    final quote = _quotes[instrument.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                instrument.symbol,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              quote == null
                  ? 'لا توجد قراءة محفوظة'
                  : quote.isLive
                      ? 'سعر مباشر حسب المصدر'
                      : 'آخر سعر؛ المصدر يذكر أنه غير حي',
              style: TextStyle(
                color: quote?.isLive == true
                    ? const Color(0xFF55D7B7)
                    : const Color(0xFFE0B879),
                fontSize: 10,
              ),
            ),
          ],
        ),
        if (quote != null) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bid  ${_price(quote.bid)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Expanded(
                child: Text(
                  'Ask  ${_price(quote.ask)}',
                  textAlign: TextAlign.left,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'وقت سعر المصدر: ${quote.asOfUtc.toIso8601String()} • Spread: ${_price(quote.spread)}',
            style: const TextStyle(color: Color(0xFF8996A4), fontSize: 9),
          ),
        ],
      ],
    );
  }
}
