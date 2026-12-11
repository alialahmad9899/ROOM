import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../data/supabase_bookings_repository.dart';

/// Opens the secure Stripe page (outside the app, in the browser): card,
/// Apple/Google Pay, PayPal. The booking turns "confirmed" when Stripe tells
/// the server it was paid.
Future<void> payNow(BuildContext context, String bookingId) async {
  final t = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final url = await startOnlinePayment(bookingId);
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } on PayStartException catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(e.kind == PayStart.notReady ? t.payNotReady : t.payFailed)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(t.payFailed)));
  }
}
