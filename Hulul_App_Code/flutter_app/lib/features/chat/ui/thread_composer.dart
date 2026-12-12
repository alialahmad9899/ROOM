import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/app_flavor.dart';
import '../../../core/drafts.dart';
import '../../../core/form_draft.dart';
import '../../../core/design/hulul_design.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../consents/consent_gate.dart';
import '../../consents/consent_store.dart' show consentProvider;
import '../../documents/data/attachment.dart';
import '../../documents/data/attachments_repository.dart';
import '../../documents/domain/attachment_rules.dart';
import '../../documents/ui/attachments_widgets.dart';
import '../../documents/ui/scan_screen.dart';
import 'chat_screen.dart' show ChatField;
import 'voice_widgets.dart';

/// The same writing bar as the chat (owner 2026-12-03: easy like WhatsApp,
/// one feel everywhere): text, paper clip, camera, one tap for voice.
class ThreadComposer extends ConsumerStatefulWidget {
  const ThreadComposer({
    super.key,
    required this.office,
    required this.hint,
    required this.onSend,
    required this.onVoice,
    this.draftName,
  });

  /// Round 19: the half-written message stays when the app is left.
  final String? draftName;

  final bool office;
  final String hint;
  final Future<void> Function(String text, List<PickedFile> files) onSend;
  final Future<void> Function(PickedFile file, int seconds, String? wave) onVoice;

  @override
  ConsumerState<ThreadComposer> createState() => _ThreadComposerState();
}

class _ThreadComposerState extends ConsumerState<ThreadComposer> {
  final _text = TextEditingController();
  List<PickedFile> _files = [];
  bool _busy = false;

  FormDraft? _draft;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    if (widget.draftName != null) {
      _draft = FormDraft(store: ref.read(draftStoreProvider), name: widget.draftName!, fields: {'text': _text})
        ..start();
    }
  }

  @override
  void dispose() {
    _draft?.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() f) async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await f();
    } on StorageFullException {
      messenger.showSnackBar(SnackBar(content: Text(t.attStorageFull)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.authNetwork)));
    }
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    await _guard(() async {
      await widget.onSend(_text.text, _files);
      _text.clear();
      await _draft?.save(); // empty again = no draft
      _files = [];
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _add(Future<List<PickedFile>> Function() pick) async {
    if (_files.length >= maxAttachments) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).attTooMany(maxAttachments))));
      return;
    }
    final picked = await pick();
    if (picked.isNotEmpty && mounted) setState(() => _files = [..._files, ...picked]);
  }

  @override
  Widget build(BuildContext context) {
    final surface = widget.office
        ? HululDesign.officeSurface
        : HululDesign.clientSurface;
    final border = widget.office
        ? HululDesign.officeLine
        : HululDesign.clientLine;
    final raised = widget.office
        ? HululDesign.officeRaised
        : HululDesign.clientRaised;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: border)),
      ),
      child: Material(
        color: surface,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_files.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: raised,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: AttachmentsPicker(
                    files: _files,
                    onChanged: (f) => setState(() => _files = f),
                    single: true,
                  ),
                ),
              ),
            ),
        ChatComposer(
          field: ChatField(
            controller: _text,
            hint: widget.hint,
            onAttach: () => _add(() => pickAttachments(context, alreadyPicked: _files.length)),
            onCamera: () => _add(() async => [?await openScanner(context)]),
          ),
          canSend: !_busy && (_text.text.trim().isNotEmpty || _files.isNotEmpty),
          enabled: !_busy,
          onSend: _send,
          voiceReady: () => isAdminApp || widget.office || ref.read(consentProvider) != null,
          onVoiceBlocked: () async {
            await ensureSensitiveConsent(context);
          },
          onVoice: (f, s, w) => _guard(() => widget.onVoice(f, s, w)),
        ),
        ]),
      ),
    );
  }
}
