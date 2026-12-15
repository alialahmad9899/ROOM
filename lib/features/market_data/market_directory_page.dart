import 'package:material_ui/material_ui.dart';

import '../../domain/market/market_catalog.dart';

class MarketDirectoryPage extends StatelessWidget {
  const MarketDirectoryPage({
    required this.activeInstrumentId,
    required this.activeSourceName,
    super.key,
  });

  final String activeInstrumentId;
  final String activeSourceName;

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
              'لا يعرض ORBIT سعراً أو تحليلاً لسوق قبل توصيل مصدره والتحقق من سلامة بياناته.',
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
                'السوق المفعّل حالياً',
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
            'المصدر الحالي: ' + activeSourceName,
            style: const TextStyle(color: Color(0xFFB4C4D0), fontSize: 12),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF55D7B7), size: 16),
              SizedBox(width: 6),
              Text(
                'بيانات الشموع مفعّلة',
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
            instrument.symbol + '  •  ' + instrument.typeLabel,
            style: const TextStyle(color: Color(0xFF8996A4), fontSize: 11),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              enabled ? 'مفعّل' : 'قيد الربط',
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
              enabled ? 'شموع + سعر' : 'لا توجد بيانات بعد',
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
              'ملاحظة حول GCC Brokers',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 7),
            Text(
              'تم تسجيل رموز XAUUSD وXAGUSD وUSOIL وUS100. صفحة الأسعار العامة لدى الوسيط مرجع لحساب Standard فقط، ولا توفر وحدها إثباتاً لتطابق حسابك أو تغذية تاريخية للشموع. ستبقى هذه الأسواق غير مفعّلة حتى اعتماد مصدر مناسب.',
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
          'الرمز ' +
              instrument.symbol +
              ' مسجّل في ORBIT، لكن موصل السعر التاريخي والحي لم يُعتمد بعد. لن نعرض سعراً بديلاً على أنه سعر GCC Brokers.',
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
