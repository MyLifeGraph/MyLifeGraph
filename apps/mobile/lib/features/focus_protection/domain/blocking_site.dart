/// A plan stores only the selected host or path prefix. Queries, fragments
/// and user info are never part of a rule.
class BlockingSite {
  const BlockingSite._(this.host, this.path);

  final String host;
  final String path;
  String get target => '$host$path';
  String get section =>
      path.isEmpty ? host : '$host/${path.substring(1).split('/').first}';

  static const social = [
    'instagram.com',
    'reddit.com',
    'x.com',
    'facebook.com',
  ];
  static const video = ['youtube.com', 'twitch.tv'];
  static const _known = [...social, ...video];
  static final _host = RegExp(
    r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$',
  );

  static BlockingSite? parse(String value) {
    var raw = value.trim().split(RegExp('[?#]')).first;
    if (raw.isEmpty ||
        raw.contains(RegExp(r'[\x00-\x20\\\x7f]')) ||
        raw.contains(RegExp(r'%(?![a-fA-F0-9]{2})'))) {
      return null;
    }
    final bare = raw.toLowerCase();
    for (final known in _known) {
      if (bare == known.split('.').first) return BlockingSite._(known, '');
    }
    if (!raw.contains(RegExp('^https?://', caseSensitive: false))) {
      raw = 'https://$raw';
    }
    final authority = raw.substring(raw.indexOf('://') + 3).split('/').first;
    if (authority.contains(RegExp(r'[@%]')) || authority.endsWith(':')) {
      return null;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && (uri.port < 1 || uri.port > 65535))) {
      return null;
    }
    var host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
    if (host.length > 253 || !_host.hasMatch(host)) return null;
    // Do not guess the registrable domain for arbitrary multi-tenant sites.
    for (final known in _known) {
      if (host == 'www.$known' || host == 'm.$known') host = known;
    }
    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    if (path.length > 1024 ||
        path.contains('//') ||
        path.contains(RegExp(r'%(?:00|0a|0d)', caseSensitive: false))) {
      return null;
    }
    return BlockingSite._(host, path);
  }

  static bool covers(String rule, String candidate) {
    final parts = rule.split('/');
    final host = candidate.split('/').first;
    if (host != parts.first && !host.endsWith('.${parts.first}')) return false;
    final prefix = rule.substring(parts.first.length);
    final path = candidate.substring(host.length);
    return prefix.isEmpty || path == prefix || path.startsWith('$prefix/');
  }
}
