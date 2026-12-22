import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/composition/widgets/push_settings_entry.dart';
import 'package:my_life_graph/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:my_life_graph/features/notifications/presentation/pages/push_settings_page.dart';

void main() {
  test('both settings destinations forward the selected reminder', () {
    final push =
        reminderEditor(push: true, target: 'streak', embedded: true)
            as PushSettingsPage;
    expect(push.target, 'streak');
    expect(push.embedded, isTrue);
    final banners =
        reminderEditor(push: false, target: 'weekly')
            as NotificationSettingsPage;
    expect(banners.target, 'weekly');
    expect(banners.embedded, isFalse);
  });
}
