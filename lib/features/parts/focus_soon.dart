import 'package:material_ui/material_ui.dart';

/// Goes into a field after a button was pressed. Not at once: in a browser the button itself takes the focus at the end of the tap, and the field would lose
/// it again.
extension FocusSoon on State {
  void focusSoon(FocusNode node) => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      if (mounted) node.requestFocus();
    })
    ..ensureVisualUpdate();
}
