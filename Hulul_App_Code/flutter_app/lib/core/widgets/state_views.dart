import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Shared loading / empty / error views so every screen looks the same.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.search_off});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _Centered(
        icon: icon,
        title: message,
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Centered(
      icon: Icons.error_outline,
      title: t.errorTitle,
      action: FilledButton(onPressed: onRetry, child: Text(t.retry)),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.icon, required this.title, this.action});

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [AppColors.softBlue, Color(0x00E8F0FC)]),
              ),
              child: Icon(icon, size: 44, color: AppColors.primary.withValues(alpha: 0.7)),
            )
                .animate()
                .fadeIn(duration: 300.ms)
                .scale(begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack, duration: 420.ms),
            const SizedBox(height: AppSpace.m),
            Text(title,
                    style: theme.textTheme.titleMedium?.copyWith(color: AppColors.muted, height: 1.5),
                    textAlign: TextAlign.center)
                .animate()
                .fadeIn(delay: 120.ms, duration: 300.ms),
            if (action != null) ...[const SizedBox(height: AppSpace.m), action!],
          ],
        ),
      ),
    );
  }
}
