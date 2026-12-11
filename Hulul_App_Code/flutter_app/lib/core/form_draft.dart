import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'drafts.dart';

/// Round 19 (owner 2026-12-09): "إذا الزبون عم يعبّي بياناته وطلع من
/// التطبيق، يرجع يلاقي كلشي محفوظ" - for EVERY form, not only the new
/// request. One small helper any form state can hold:
///
///   late final _draft = FormDraft(store: ref.read(draftStoreProvider),
///       name: 'vollmacht', fields: {'name': _name, ...});
///   initState: _draft.start(onRestored: () => showDraftRestored(context, _draft));
///   after a successful send/save: await _draft.done();
///   dispose (BEFORE the controllers): _draft.dispose();
///
/// Saved encrypted on the phone ([DraftStore]), 0.7 s after typing stops,
/// when the app goes to the background and when the page closes. Nothing
/// is kept when the form is as it was opened.
class FormDraft with WidgetsBindingObserver {
  FormDraft({
    required this.store,
    required this.name,
    required this.fields,
    this.extra,
    this.applyExtra,
  });

  final DraftStore store;
  final String name;
  final Map<String, TextEditingController> fields;

  /// Choices that are not text (dates, chips ...), as JSON values.
  final Map<String, dynamic> Function()? extra;
  final void Function(Map<String, dynamic>)? applyExtra;

  String? _initial;
  Map<String, String> _initialTexts = const {};
  Timer? _timer;
  bool _done = false;
  bool _restoring = false;
  bool _started = false;

  Map<String, dynamic> _data() => {
        'f': {for (final e in fields.entries) e.key: e.value.text},
        'x': extra?.call() ?? const <String, dynamic>{},
      };

  /// Begin watching. The form as it is now counts as "nothing typed".
  Future<void> start({VoidCallback? onRestored}) async {
    if (_started) return;
    _started = true;
    _initial = jsonEncode(_data());
    _initialTexts = {for (final e in fields.entries) e.key: e.value.text};
    for (final c in fields.values) {
      c.addListener(changed);
    }
    WidgetsBinding.instance.addObserver(this);
    Map<String, dynamic>? d;
    try {
      d = await store.read(name);
    } catch (_) {
      d = null; // a damaged draft never blocks the form
    }
    if (d == null || _done) return;
    _restoring = true;
    try {
      final f = (d['f'] as Map?)?.cast<String, dynamic>() ?? const {};
      for (final e in fields.entries) {
        final v = f[e.key];
        if (v is String) e.value.text = v;
      }
      final x = (d['x'] as Map?)?.cast<String, dynamic>();
      if (x != null && x.isNotEmpty) applyExtra?.call(x);
    } catch (_) {
      // keep what could be restored
    } finally {
      _restoring = false;
    }
    if (jsonEncode(_data()) != _initial) onRestored?.call();
  }

  /// Call when a choice (not a text field) changed.
  void changed() {
    if (_done || _restoring || !_started) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 700), save);
  }

  Future<void> save() async {
    _timer?.cancel();
    if (_done || !_started) return;
    final data = _data(); // read now, before the controllers may go
    if (jsonEncode(data) == _initial) {
      await store.clear(name);
    } else {
      await store.write(name, data);
    }
  }

  /// Sent or saved: the draft is gone.
  Future<void> done() async {
    _done = true;
    _timer?.cancel();
    await store.clear(name);
  }

  /// "امسحو": back to the form as it was opened.
  Future<void> discard() async {
    _restoring = true;
    for (final e in fields.entries) {
      e.value.text = _initialTexts[e.key] ?? '';
    }
    _restoring = false;
    await store.clear(name);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) save();
  }

  /// Call in the State's dispose BEFORE the controllers are disposed.
  void dispose() {
    if (!_started) return;
    WidgetsBinding.instance.removeObserver(this);
    for (final c in fields.values) {
      c.removeListener(changed);
    }
    if (!_done) save();
    _timer?.cancel();
  }
}

/// The same short note the new-request form shows, with "امسحو".
void showDraftRestored(BuildContext context, FormDraft draft, {VoidCallback? afterDiscard}) {
  if (!context.mounted) return;
  final t = AppLocalizations.of(context);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(t.draftRestored),
    duration: const Duration(seconds: 6),
    action: SnackBarAction(
      label: t.draftDiscard,
      onPressed: () async {
        await draft.discard();
        afterDiscard?.call();
      },
    ),
  ));
}
