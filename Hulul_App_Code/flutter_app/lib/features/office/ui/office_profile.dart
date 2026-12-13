import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hulul_design.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../documents/ui/attachments_widgets.dart' show showFileBytes;
import '../../wallet/data/profile_share.dart';

/// Client file (office): "ملفه الشخصي" when the client turned on
/// "خلّي المكتب يشوف ملفي" (owner 2026-12-06). Shown only then.
class OfficeProfileButton extends ConsumerWidget {
  const OfficeProfileButton({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final shared = ref.watch(officeProfileFlagsProvider(clientId)).value?.contains(clientId) ?? false;
    if (!shared) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FilledButton.icon(
        key: const Key('office-profile'),
        style: FilledButton.styleFrom(
          backgroundColor: HululDesign.officePrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => OfficeProfileScreen(clientId: clientId))),
        icon: const Icon(Icons.folder_shared_outlined),
        label: Text(t.pshareOfficeBtn),
      ),
    );
  }
}

/// Opening this page writes a log line the client sees (office_open_profile).
class OfficeProfileScreen extends StatefulWidget {
  const OfficeProfileScreen({super.key, required this.clientId});

  final String clientId;

  @override
  State<OfficeProfileScreen> createState() => _OfficeProfileScreenState();
}

class _OfficeProfileScreenState extends State<OfficeProfileScreen> {
  late Future<OfficeProfile?> _load = officeOpenProfile(widget.clientId);

  Future<void> _open(SharedFile f) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context);
    try {
      final bytes = await officeProfileFile(f.path);
      if (mounted) await showFileBytes(context, f.name, bytes);
    } catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(isStorageRefusal(e) ? t.pshareNoAccess : t.pshareFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: HululDesign.officeCanvas,
      ),
      child: Scaffold(
      backgroundColor: HululDesign.officeCanvas,
      appBar: AppBar(
        title: Text(t.pshareOfficeBtn, style: const TextStyle(
          color: HululDesign.officeInk, fontWeight: FontWeight.w800,
        )),
        backgroundColor: HululDesign.officeCanvas,
        foregroundColor: HululDesign.officeInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: FutureBuilder<OfficeProfile?>(
        future: _load,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) {
            return ErrorView(onRetry: () => setState(() => _load = officeOpenProfile(widget.clientId)));
          }
          final p = snap.data;
          if (p == null) return EmptyView(message: t.pshareOfficeNone);
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 28),
            children: [
              if (p.updatedAt != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: HululDesign.officeRaised,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: HululDesign.officeLine),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sync_outlined, color: HululDesign.officePrimary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.pshareOfficeUpdated(DateFormat('dd.MM.yyyy HH:mm').format(p.updatedAt!)),
                          style: const TextStyle(color: HululDesign.officeInk, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                t.pshareOfficeLogged,
                style: const TextStyle(color: HululDesign.officeMuted, fontSize: 11),
              ),
              const SizedBox(height: 14),
              for (final person in p.people) ...[
                HululPanel(
                  padding: EdgeInsets.zero,
                  color: HululDesign.officeSurface,
                  borderColor: HululDesign.officeLine,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.fromSTEB(14, 11, 14, 11),
                        decoration: const BoxDecoration(
                          color: HululDesign.officeRaised,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(18),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline, color: HululDesign.officePrimary, size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                person.person,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: HululDesign.officeInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 8, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SelectableText(person.text, style: const TextStyle(height: 1.5)),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: IconButton(
                                tooltip: t.copy,
                                icon: const Icon(Icons.copy, size: 20, color: HululDesign.officePrimary),
                                onPressed: () => Clipboard.setData(ClipboardData(text: person.text)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final f in p.files.where((f) => f.person == person.person))
                        ListTile(
                          key: ValueKey('office-profile-file-${f.path}'),
                          contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 0, 10, 4),
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: HululDesign.officeRaised,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              f.name.toLowerCase().endsWith('.pdf')
                                  ? Icons.picture_as_pdf_outlined
                                  : Icons.image_outlined,
                              color: HululDesign.officePrimary,
                            ),
                          ),
                          title: Text(f.doc, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.open_in_new, color: HululDesign.officeMuted),
                          onTap: () => _open(f),
                        ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ],
          );
        },
      ),
      ),
    );
  }
}
