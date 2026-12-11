import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_flavor.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'consent_store.dart';

/// Before the first photo, PDF, scan or voice message: asks once for the
/// sensitive-data consent. True = may go on.
/// Never in the admin app (owner round 14): the office works under its own
/// duties, the client consent is a client matter.
Future<bool> ensureSensitiveConsent(BuildContext context) async {
  if (isAdminApp) return true;
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(consentProvider) != null) return true;
  final t = AppLocalizations.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.shield_outlined, color: AppColors.gold, size: 34),
      title: Text(t.consentAskTitle),
      content: Text(t.consentAskText, style: const TextStyle(height: 1.55)),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(c, false);
            context.push('/legal/privacy');
          },
          child: Text(t.consentReadPrivacy),
        ),
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.cancel)),
        FilledButton(
          key: const Key('consent-yes'),
          onPressed: () => Navigator.pop(c, true),
          child: Text(t.consentAgree),
        ),
      ],
    ),
  );
  if (yes != true) return false;
  await container.read(consentProvider.notifier).give();
  return true;
}
