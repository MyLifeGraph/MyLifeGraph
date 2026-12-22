import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu_icon.dart';
import '../../features/health_connect/presentation/health_connect_page.dart';

class HealthConnectSettingsEntry extends StatelessWidget {
  const HealthConnectSettingsEntry({super.key, this.result});
  final String? result;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const AppMenuIcon(AppIcons.heartbeat),
    title: const Text('Health Connect'),
    subtitle: result == null ? null : Text(result!),
    trailing: const AppMenuIcon.end(),
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const HealthConnectPage())),
  );
}
