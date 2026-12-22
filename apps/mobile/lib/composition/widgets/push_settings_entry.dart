import 'package:flutter/material.dart';

import '../../features/notifications/presentation/pages/notification_settings_page.dart';
import '../../features/notifications/presentation/pages/push_settings_page.dart';

/// Settings can reuse either editor in the desktop pane without depending
/// on another feature's presentation layer.
Widget reminderEditor({
  required bool push,
  String? target,
  bool embedded = false,
}) => push
    ? PushSettingsPage(target: target, embedded: embedded)
    : NotificationSettingsPage(target: target, embedded: embedded);
