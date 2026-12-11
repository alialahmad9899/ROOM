import 'package:material_ui/material_ui.dart';

/// Owner round 9: when a form misses something, take the client straight
/// to the first missing field (it is already red) so he can fill it in.

/// Scrolls to the first field of [form] that failed validation. Call after
/// validate(). Returns false when every built field is fine (a field that
/// is scrolled far out of view may not be built; check the data too).
bool scrollToFirstInvalid(GlobalKey<FormState> form) {
  final state = form.currentState;
  if (state == null) return false;
  final bad = state.validateGranularly();
  if (bad.isEmpty) return false;
  // validateGranularly has no order: take the one highest on the screen.
  FormFieldState<Object?>? first;
  double top = double.infinity;
  for (final f in bad) {
    final box = f.context.findRenderObject();
    if (box is! RenderBox || !box.attached) continue;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < top) {
      top = y;
      first = f;
    }
  }
  if (first == null) return false;
  Scrollable.ensureVisible(first.context,
      alignment: 0.2, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  return true;
}

/// Scrolls to a part of the screen that is not a form field (a file
/// picker, a tick box) marked with [key].
void showMissing(GlobalKey key) {
  final c = key.currentContext;
  if (c == null) return;
  Scrollable.ensureVisible(c,
      alignment: 0.2, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
}

/// Round 18 (owner): every form, on send with something missing, goes to
/// the FIRST missing thing on the screen (top-most), whether it is a form
/// field ([form]) or another marked part ([marks]: a picker, a tick box,
/// the voice/text story). The missing parts are already shown red.
/// Returns true when something was missing.
bool scrollToFirstMissing({GlobalKey<FormState>? form, List<GlobalKey> marks = const []}) {
  final targets = <BuildContext>[];
  final state = form?.currentState;
  if (state != null) {
    for (final f in state.validateGranularly()) {
      targets.add(f.context);
    }
  }
  for (final k in marks) {
    final c = k.currentContext;
    if (c != null) targets.add(c);
  }
  BuildContext? first;
  double top = double.infinity;
  for (final c in targets) {
    final box = c.findRenderObject();
    if (box is! RenderBox || !box.attached) continue;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < top) {
      top = y;
      first = c;
    }
  }
  if (first == null) return targets.isNotEmpty || marks.isNotEmpty;
  Scrollable.ensureVisible(first,
      alignment: 0.2, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  return true;
}
