import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/server_config.dart';
import 'call_backend.dart';

/// Client: true while their confirmed call consultation is on (1 min before
/// the start until the booked end): the chat shows "call the office".
/// Asked again every minute while the chat is open.
final callConsultationNowProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (!serverConfigured) return false;
  final t = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(t.cancel);
  return callConsultationNow();
});

/// Office (owner 2026-12-01: "calls are open, anyone can call"): the call
/// button for a client shows only while that client's confirmed call
/// consultation is on. The server checks the same (0028).
final officeCallNowProvider = FutureProvider.autoDispose.family<bool, String>((ref, client) async {
  if (!serverConfigured) return false;
  final t = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(t.cancel);
  return callConsultationNow(client);
});
