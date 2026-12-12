import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/push.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_repository.dart';

/// Round 20: one small line in Settings (both apps) that says why the phone
/// gets no notifications, with a button to run the registration again.
/// Only for a signed-in account on a server (that is when Push.start runs).
class PushStatusTile extends ConsumerWidget {
  const PushStatusTile({super.key, this.push, this.configured});

  /// Tests: pretend the Firebase values exist.
  final bool? configured;

  /// Tests give their own status holder.
  final Push? push;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authEmailProvider).value == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final p = push ?? Push.instance;
    final on = configured ?? pushConfigured;
    return ValueListenableBuilder<PushStatus>(
      valueListenable: p.status,
      builder: (context, s, _) {
        final text = !on
            ? t.pushNotSet
            : switch (s.phase) {
                PushPhase.ok => t.pushOk,
                PushPhase.starting => t.pushStarting,
                PushPhase.failed => t.pushFailed(s.error ?? ''),
                PushPhase.off => t.pushStarting,
              };
        final failed = on && s.phase == PushPhase.failed;
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(11, 8, 6, 8),
            decoration: BoxDecoration(
              color: failed ? AppColors.errorSoft : AppColors.softBlue,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(
                color: failed ? AppColors.error.withValues(alpha: .22) : AppColors.line,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  failed ? Icons.notifications_off_outlined : Icons.notifications_active_outlined,
                  size: 18,
                  color: failed ? AppColors.error : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    key: const Key('push-status'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: failed ? AppColors.error : AppColors.ink,
                    ),
                  ),
                ),
                if (on && s.phase != PushPhase.starting)
                  TextButton(
                    key: const Key('push-retry'),
                    onPressed: p.retry,
                    child: Text(t.pushRetry),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
