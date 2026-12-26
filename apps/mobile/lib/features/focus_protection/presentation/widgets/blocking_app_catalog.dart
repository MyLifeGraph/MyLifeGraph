import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';

/// Indexed once per installed-app snapshot. A retry replaces the entire index,
/// including decoded icons. A search or a selection only changes visibility.
class BlockingAppCatalog {
  BlockingAppCatalog(List<Map> apps) {
    for (final app in apps) {
      final id = app['packageName'] as String;
      if (_byId.containsKey(id)) continue;
      _byId[id] = app;
      _searchLabels[id] = '${app['label']} $id'.toLowerCase();
      if (app['category'] == 'Games') games.add(id);
      if (_socialPackages.contains(id)) social.add(id);
    }
    _ids = List.unmodifiable(_byId.keys);
  }

  final _byId = <String, Map>{};
  final _searchLabels = <String, String>{};
  final _icons = <String, Uint8List?>{};
  final games = <String>{};
  final social = <String>{};
  late final List<String> _ids;

  String label(String id) => _byId[id]!['label'] as String;

  List<String> visibleIds(String search, Set<String> selected) {
    if (search.isEmpty) return _ids;
    return [
      for (final id in _ids)
        if (selected.contains(id) || _searchLabels[id]!.contains(search)) id,
    ];
  }

  Uint8List? icon(String id) => _icons.putIfAbsent(id, () {
    final data = _byId[id]?['icon'];
    if (data is! String || data.isEmpty) return null;
    try {
      return base64Decode(data);
    } on FormatException {
      return null;
    }
  });

  Widget tile(
    BuildContext context, {
    required String id,
    required bool selected,
    required ValueChanged<bool> onChanged,
  }) {
    final icon = this.icon(id);
    final colors = Theme.of(context).colorScheme;
    return CheckboxListTile(
      key: ValueKey('blocking-app-$id'),
      contentPadding: EdgeInsets.zero,
      title: Tooltip(message: id, child: Text(label(id))),
      secondary: icon == null
          ? const Icon(AppIcons.devicesOutlined)
          : Image.memory(
              icon,
              width: 32,
              height: 32,
              errorBuilder: (_, _, _) => const SizedBox.square(
                dimension: 32,
                child: Icon(AppIcons.devicesOutlined),
              ),
            ),
      value: selected,
      checkboxScaleFactor: 1.25,
      activeColor: colors.primary,
      checkColor: colors.onPrimary,
      side: BorderSide(color: colors.outline, width: 2),
      onChanged: (value) => onChanged(value!),
    );
  }
}

const _socialPackages = {
  'com.instagram.android',
  'com.twitter.android',
  'com.facebook.katana',
  'com.zhiliaoapp.musically',
  'com.snapchat.android',
  'com.reddit.frontpage',
  'com.google.android.youtube',
  'com.instagram.barcelona',
  'com.linkedin.android',
  'com.pinterest',
};
