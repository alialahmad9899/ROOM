import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../arrange/data/arrange_repository.dart';
import '../../consult/data/bookings_repository.dart';
import '../../interpret/data/interpret_request.dart';
import '../../requests/data/requests_repository.dart';

/// Voice messages to the office (owner 2026-11-24): free for EVERYONE, but
/// only after the first service request (letter/case, consultation,
/// appointment, interpreter), "so people do not flood me with messages".
/// Not tied to paying: the subscription is the office service itself, so no
/// app-store billing applies. The server checks the same (0008).
bool voiceUnlocked({
  required int requests,
  required int bookings,
  required int appointments,
  required int interpreters,
}) => requests + bookings + appointments + interpreters > 0;

final voiceUnlockedProvider = Provider<bool>(
  (ref) => voiceUnlocked(
    requests: ref.watch(requestsProvider).value?.length ?? 0,
    bookings: ref.watch(bookingsProvider).value?.length ?? 0,
    appointments: ref.watch(arrangeProvider).value?.length ?? 0,
    interpreters: ref.watch(interpretProvider).where((r) => r.mine).length,
  ),
);
