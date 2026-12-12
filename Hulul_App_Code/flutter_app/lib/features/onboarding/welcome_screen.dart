import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/hulul_design.dart';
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
      backgroundColor: HululDesign.clientCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 12, 0),
              child: Row(
                children: [
                  const Flexible(
                    child: LanguageButton(color: HululDesign.clientPrimary),
                  ),
                  const Spacer(),
                  if (!last)
                    Flexible(
                      child: TextButton(
                        key: const Key('welcome-skip'),
                        onPressed: _done,
                        style: TextButton.styleFrom(
                          foregroundColor: HululDesign.clientPrimary,
                        ),
                        child: Text(
                          t.welcomeSkip,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (index) => setState(() => _page = index),
                children: [
                  for (final (icon, title, text) in pages)
                    Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HululPanel(
                              color: HululDesign.clientPrimaryDeep,
                              borderColor: HululDesign.clientPrimaryDeep,
                              radius: 30,
                              padding: const EdgeInsets.all(27),
                              child: Icon(
                                icon,
                                color: const Color(0xFFE3EEE6),
                                size: 58,
                              ),
                            ),
                            const SizedBox(height: 30),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: HululDesign.clientInk,
                                fontSize: 25,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 13),
                            Text(
                              text,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: HululDesign.clientMuted,
                                fontSize: 15,
                                height: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < pages.length; index++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == _page
                          ? HululDesign.clientPrimary
                          : HululDesign.clientLine,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 22, 22),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('welcome-next'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HululDesign.clientPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: last
                      ? _done
                      : () => _pages.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          ),
                  child: Text(
                    last ? t.welcomeStart : t.welcomeNext,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }}
