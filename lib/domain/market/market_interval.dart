enum MarketInterval {
  fifteenMinutes('15m', '15 دقيقة', Duration(minutes: 15)),
  oneHour('1h', 'ساعة', Duration(hours: 1)),
  fourHours('4h', '4 ساعات', Duration(hours: 4)),
  oneDay('1d', 'يومي', Duration(days: 1));

  const MarketInterval(this.exchangeCode, this.arabicLabel, this.duration);

  final String exchangeCode;
  final String arabicLabel;
  final Duration duration;

  static MarketInterval fromExchangeCode(String code) {
    return MarketInterval.values.firstWhere(
      (interval) => interval.exchangeCode == code,
      orElse: () => throw FormatException('Unsupported market interval: $code'),
    );
  }
}
