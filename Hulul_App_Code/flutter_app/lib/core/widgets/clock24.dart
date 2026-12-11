import 'package:material_ui/material_ui.dart';

/// Time pickers show the 24-hour clock, as everyone uses in Germany
/// (walkthrough 2026-11-25: the picker showed AM/PM).
Widget clock24(BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child ?? const SizedBox.shrink(),
    );
