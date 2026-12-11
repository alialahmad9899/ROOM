import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hulul/core/app_flavor.dart';
import 'package:hulul/app.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/onboarding/welcome_screen.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first start shows the welcome pages once', skip: isAdminApp, (tester) async {
    final places = await tester.runAsync(() => DirectoryRepository(rootBundle).all());
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(p),
        placesProvider.overrideWith((ref) async => places!),
      ],
      child: const HululApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('welcome-next')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('welcome-skip')), findsNothing); // last page
    await tester.tap(find.byKey(const Key('welcome-next')));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(p.getBool(welcomeSeenKey), isTrue);
  });
}
