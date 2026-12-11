import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_flavor.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../profile/data/profile_repository.dart';
import '../settings/locale_controller.dart';
import 'auth_repository.dart';

/// An office account in the client app, or a client account in the admin
/// app (2026-11-26): one calm screen that names the right app, and a
/// sign-out button. Nothing else of the app is reachable with that account.
class WrongAppScreen extends ConsumerWidget {
  const WrongAppScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final title = isAdminApp ? t.wrongAppClientTitle : t.wrongAppOfficeTitle;
    final body = isAdminApp ? t.wrongAppClientBody : t.wrongAppOfficeBody;
    return Scaffold(
      key: const Key('wrong-app'),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.l),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: AppColors.softBlue, shape: BoxShape.circle),
                child: const Icon(Icons.swap_horiz_rounded, size: 36, color: AppColors.primary),
              ),
              const SizedBox(height: AppSpace.m),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: AppText.xl, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: AppSpace.s),
              Text(body,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppText.m, color: AppColors.muted, height: 1.6)),
              const SizedBox(height: AppSpace.l),
              FilledButton(
                key: const Key('wrong-app-signout'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  await LocalProfileRepository(ref.read(sharedPreferencesProvider)).clear();
                  await ref.read(authRepositoryProvider)?.signOut();
                },
                child: Text(t.authSignOut),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
