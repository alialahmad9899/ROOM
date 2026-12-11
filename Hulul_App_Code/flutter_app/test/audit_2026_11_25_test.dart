import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hulul/app.dart';
import 'package:hulul/core/format.dart';
import 'package:hulul/features/chat/data/chat_repository.dart';
import 'package:hulul/features/directory/data/directory_repository.dart';
import 'package:hulul/features/directory/data/place.dart';
import 'package:hulul/features/documents/data/attachment.dart';
import 'package:hulul/features/documents/data/attachments_repository.dart';
import 'package:hulul/features/settings/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Counts downloads: a chat photo must be fetched once, not per keystroke.
class CountingStore implements AttachmentStore {
  int reads = 0;

  @override
  Future<Attachment> save(PickedFile file) async =>
      Attachment(id: 'p1', name: file.name, sizeBytes: file.bytes.length, createdAt: DateTime(2026));

  @override
  Future<Uint8List?> read(String id) async {
    reads++;
    return null; // placeholder tile is enough here
  }

  @override
  Future<void> delete(String id) async {}
}

late List<Place> _places;

Future<(Widget, CountingStore)> _app({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues({'welcome_v1': true, 'locale': 'ar', 'sub_test_v1': true, ...prefs});
  final p = await SharedPreferences.getInstance();
  final store = CountingStore();
  return (
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(p),
        placesProvider.overrideWith((ref) async => _places),
        attachmentStoreProvider.overrideWithValue(store),
      ],
      child: const HululApp(),
    ),
    store,
  );
}

void main() {
  test('translator price gets the euro sign, phone stays one LTR piece', () {
    expect(priceLabel('60'), '60 €');
    expect(priceLabel(' 45,50 '), '45,50 €');
    expect(priceLabel('45 Euro für 2 Seiten'), '45 Euro für 2 Seiten');
    expect(ltrIsolate('+49 151'), '${String.fromCharCode(0x2066)}+49 151${String.fromCharCode(0x2069)}');
    expect(ltrIsolate(''), '');
  });

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _places = await DirectoryRepository(rootBundle).all();
  });

  testWidgets('unknown address = Arabic page with a way home; /place alone = directory',
      (tester) async {
    final (app, _) = await _app();
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/nope');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('not-found')), findsOneWidget);
    expect(find.text('ارجع للرئيسية'), findsOneWidget);
    await tester.tap(find.text('ارجع للرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('not-found')), findsNothing);

    // Reload of /place loses its data: no crash, the directory opens.
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/place');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('chat photo is downloaded once, not on every typed letter', skip: true /* No general chat for clients since 2026-12-06 (composer is office-only, needs a server) */, (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tmp = await SharedPreferences.getInstance();
    final photo = Attachment(id: 'p1', name: 'a.jpg', sizeBytes: 10, createdAt: DateTime(2026));
    await LocalChatRepository(tmp).send('', files: [photo]);
    final (app, store) = await _app(prefs: {'chat_v1': tmp.getString('chat_v1')!});
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/chat');
    await tester.pumpAndSettle();
    expect(store.reads, 1);
    await tester.enterText(find.byKey(const Key('chat-text')), 'م');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('chat-text')), 'مر');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('chat-text')), 'مرحبا');
    await tester.pumpAndSettle();
    expect(store.reads, 1);
  });
}
