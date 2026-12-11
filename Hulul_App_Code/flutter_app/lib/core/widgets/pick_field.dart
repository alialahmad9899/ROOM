import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// One choice in a [PickField] / [showPickSheet].
class PickItem<T> {
  const PickItem(this.value, this.label, {this.icon, this.sub});
  final T value;
  final String label;
  final IconData? icon;
  final String? sub;
}

/// List of choices in a bottom sheet that is easy to close (owner
/// 2026-11-24: the drop-down list covered the screen): a big ✕, a drag
/// handle, tap outside or the back button. Returns null when closed.
Future<T?> showPickSheet<T>(
  BuildContext context, {
  required String title,
  required List<PickItem<T>> items,
  T? selected,
  Widget? footer,
}) {
  final t = AppLocalizations.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .75),
    builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 4),
        child: Row(children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: AppText.l, fontWeight: FontWeight.w800)),
          ),
          IconButton(
            key: const Key('pick-close'),
            tooltip: t.close,
            icon: const Icon(Icons.close, size: 26),
            onPressed: () => Navigator.pop(ctx),
          ),
        ]),
      ),
      const Divider(height: 1),
      Flexible(
        child: ListView(shrinkWrap: true, children: [
          for (final it in items)
            ListTile(
              key: ValueKey('pick-${it.value}'),
              leading: it.icon == null ? null : Icon(it.icon, color: AppColors.primary),
              title: Text(it.label, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: it.sub == null ? null : Text(it.sub!),
              trailing: it.value == selected
                  ? const Icon(Icons.check_circle, color: AppColors.ok)
                  : null,
              onTap: () => Navigator.pop(ctx, it.value),
            ),
          ?footer,
          const SizedBox(height: 12),
        ]),
      ),
    ]),
  );
}

/// A field that shows the chosen value and opens [showPickSheet] on tap.
class PickField<T> extends StatelessWidget {
  const PickField({
    super.key,
    required this.title,
    required this.items,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final String title;
  final List<PickItem<T>> items;
  final T? value;
  final ValueChanged<T> onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    PickItem<T>? cur;
    for (final it in items) {
      if (it.value == value) cur = it;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.button),
      onTap: () async {
        final v = await showPickSheet<T>(context, title: title, items: items, selected: value);
        if (v != null) onChanged(v);
      },
      child: InputDecorator(
        decoration: const InputDecoration(suffixIcon: Icon(Icons.expand_more)),
        isEmpty: cur == null,
        child: Row(children: [
          if (cur?.icon != null) ...[
            Icon(cur!.icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(cur?.label ?? hint ?? title,
                overflow: TextOverflow.ellipsis,
                style: cur == null ? const TextStyle(color: AppColors.muted) : null),
          ),
        ]),
      ),
    );
  }
}
