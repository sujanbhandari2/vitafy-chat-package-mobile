import 'package:flutter/material.dart';

/// Host-provided layout chrome (for example a floating tab bar) that sits above
/// the messenger subtree in the widget stack.
///
/// Package modal sheets cannot paint over that chrome, so they add
/// [bottomObstacle] as padding to keep actions visible.
class MessengerHostChrome extends InheritedWidget {
  const MessengerHostChrome({
    super.key,
    required this.bottomObstacle,
    this.onHostModalSheetVisibilityChanged,
    required super.child,
  });

  final double bottomObstacle;

  /// Notifies the host when package modal bottom sheets open or close so chrome
  /// above the navigator (for example a floating tab bar) can be hidden.
  final ValueChanged<bool>? onHostModalSheetVisibilityChanged;

  static void setHostModalSheetVisible(BuildContext context, bool visible) {
    context
        .findAncestorWidgetOfExactType<MessengerHostChrome>()
        ?.onHostModalSheetVisibilityChanged
        ?.call(visible);
  }

  static double bottomObstacleOf(BuildContext context) {
    final obstacle = context
        .dependOnInheritedWidgetOfExactType<MessengerHostChrome>()
        ?.bottomObstacle;
    if (obstacle == null || obstacle <= 0) {
      return 0;
    }
    return obstacle;
  }

  @override
  bool updateShouldNotify(MessengerHostChrome oldWidget) {
    return bottomObstacle != oldWidget.bottomObstacle ||
        onHostModalSheetVisibilityChanged !=
            oldWidget.onHostModalSheetVisibilityChanged;
  }
}
