import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../settings/language_button.dart';
import '../settings/locale_controller.dart';

/// Shown once on the first start (key in SharedPreferences).
const welcomeSeenKey = 'welcome_v1';

/// First start: 4 short pages that say what Hulul does.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await ref.read(sharedPreferencesProvider).setBool(welcomeSeenKey, true);
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final pages = [
      (Icons.handshake_outlined, t.welcome1Title, t.welcome1Text),
      (Icons.document_scanner_outlined, t.welcome2Title, t.welcome2Text),
      (Icons.lock_outline, t.welcome4Title, t.welcome4Text),
    ];
    final last = _page == pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Row(children: [
              const Flexible(child: LanguageButton(color: AppColors.primary)),
              const Spacer(),
              if (!last)
                Flexible(
                  child: TextButton(
                    key: const Key('welcome-skip'),
                    onPressed: _done,
                    style: TextButton.styleFrom(foregroundColor: AppColors.primaryStrong),
                    child: Text(t.welcomeSkip, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                for (final (icon, title, text) in pages)
                  // Centred, and scrolls when the phone is turned (landscape
                  // cut 31 px at 640x360, full check 2026-11-26).
                  Center(
                    child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.line, width: 1.5),
                          boxShadow: appShadow,
                        ),
                        child: Icon(icon, color: AppColors.primary, size: 56),
                      ),
                      const SizedBox(height: 32),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: AppText.xxl,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          )),
                      const SizedBox(height: 14),
                      Text(text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: AppText.l,
                            height: 1.6,
                          )),
                    ]),
                  )),
              ],
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == _page ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.primary : AppColors.ice,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('welcome-next'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: last
                    ? _done
                    : () => _pages.nextPage(
                        duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                child: Text(last ? t.welcomeStart : t.welcomeNext,
                    style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
