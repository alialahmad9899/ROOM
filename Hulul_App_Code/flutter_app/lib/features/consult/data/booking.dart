enum ConsultMode { office, call }

enum BookingStatus { awaitingPayment, confirmed, cancelled }

/// How the consultation is paid (owner 2026-11-24): online = Stripe or
/// PayPal; office = in cash/card at the office on the day.
enum PayMethod { online, office }

/// In the office the client chooses; a remote consultation (call) is paid
/// online only.
List<PayMethod> payMethodsFor(ConsultMode mode) =>
    mode == ConsultMode.office ? PayMethod.values : const [PayMethod.online];

/// Topics offered for a consultation (owner's list, 2026-11-22).
enum ConsultTopic {
  sozial, jc, kg, aufenthalt, nieder, einb, heirat, scheidung, unterhalt,
  arbeit, vertrag, schule, miete, kk, pflege, schulden, other
}

class Booking {
  const Booking({
    required this.id,
    required this.mode,
    required this.minutes,
    required this.topic,
    required this.start,
    required this.priceEuro,
    required this.createdAt,
    this.status = BookingStatus.awaitingPayment,
    this.payMethod = PayMethod.online,
    this.userId,
    this.clientName = '',
    this.clientPhone = '',
    this.paidAt,
  });

  /// When it was paid (online or marked by the office); null = not yet.
  /// Round 14: a booking in a free time confirms itself; paying is separate.
  final DateTime? paidAt;

  bool get paid => paidAt != null;

  Booking copyWith({BookingStatus? status, DateTime? paidAt}) => Booking(
        id: id,
        mode: mode,
        minutes: minutes,
        topic: topic,
        start: start,
        priceEuro: priceEuro,
        createdAt: createdAt,
        status: status ?? this.status,
        payMethod: payMethod,
        userId: userId,
        clientName: clientName,
        clientPhone: clientPhone,
        paidAt: paidAt ?? this.paidAt,
      );

  /// Server, office: who booked (a client who only booked has no other row).
  final String clientName;
  final String clientPhone;

  final String id;
  final ConsultMode mode;
  final int minutes;
  final ConsultTopic topic;
  final DateTime start;
  final int priceEuro;
  final DateTime createdAt;
  final BookingStatus status;
  final PayMethod payMethod;

  /// Whose booking (server only; the office calls this client).
  final String? userId;

  DateTime get end => start.add(Duration(minutes: minutes));

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode.name,
        'minutes': minutes,
        'topic': topic.name,
        'start': start.toIso8601String(),
        'price': priceEuro,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'pay': payMethod.name,
        if (paidAt != null) 'paidAt': paidAt!.toIso8601String(),
      };

  static Booking fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        mode: ConsultMode.values.byName(j['mode'] as String),
        minutes: j['minutes'] as int,
        topic: ConsultTopic.values.asNameMap()[j['topic']] ?? ConsultTopic.other,
        start: DateTime.parse(j['start'] as String),
        priceEuro: j['price'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        status: BookingStatus.values.asNameMap()[j['status']] ?? BookingStatus.awaitingPayment,
        payMethod: PayMethod.values.asNameMap()[j['pay']] ?? PayMethod.online,
        paidAt: j['paidAt'] == null ? null : DateTime.parse(j['paidAt'] as String),
      );
}
