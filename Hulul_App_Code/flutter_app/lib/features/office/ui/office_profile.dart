import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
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
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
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
    return Scaffold(
      appBar: AppBar(title: Text(t.pshareOfficeBtn)),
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
            padding: const EdgeInsets.all(AppSpace.m),
            children: [
              if (p.updatedAt != null)
                Text(
                  t.pshareOfficeUpdated(DateFormat('dd.MM.yyyy HH:mm').format(p.updatedAt!)),
                  style: const TextStyle(color: AppColors.muted),
                ),
              Text(
                t.pshareOfficeLogged,
                style: const TextStyle(color: AppColors.muted, fontSize: AppText.xs),
              ),
              const SizedBox(height: 12),
              for (final person in p.people) ...[
                Text(
                  person.person,
                  style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SelectableText(person.text, style: const TextStyle(height: 1.45)),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: IconButton(
                            tooltip: t.copy,
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () => Clipboard.setData(ClipboardData(text: person.text)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final f in p.files.where((f) => f.person == person.person))
                  ListTile(
                    key: ValueKey('office-profile-file-${f.path}'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      f.name.toLowerCase().endsWith('.pdf') ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                      color: AppColors.navy,
                    ),
                    title: Text(f.doc),
                    subtitle: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _open(f),
                  ),
                const SizedBox(height: 16),
              ],
            ],
          );
        },
      ),
    );
  }
}
