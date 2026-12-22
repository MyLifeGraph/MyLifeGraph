part of 'settings_page.dart';

enum _Item {
  profile(
    'Profile',
    AppIcons.personOutlineRounded,
    'name email account profil konto',
  ),
  setup(
    'Setup and commitments',
    AppIcons.slidersHorizontal,
    'planning focus semester schedule university study courses termine einrichten kurse stundenplan vorlesungen uni',
  ),
  block(
    'App blocking',
    AppIcons.lockOutline,
    'focus apps websites sperre limits phone lock nfc discipline disziplin blockieren',
  ),
  budget(
    'Daily preparation budget',
    AppIcons.timerOutlined,
    'planning focus minutes exam assignment zeitbudget zeitlimit lernen pruefung',
  ),
  learn(
    'Personal learning',
    AppIcons.psychologyAltOutlined,
    'planning insights timing patterns muster personalisierung',
  ),
  push(
    'Push reminders',
    AppIcons.notificationsActiveOutlined,
    'android important reminders notifications benachrichtigungen push erinnerungen',
  ),
  banners(
    'In-app reminders',
    AppIcons.chatCentered,
    'notifications in app banners benachrichtigungen erinnerungen',
  ),
  health(
    'Health Connect',
    AppIcons.heartbeat,
    'connections garmin fitness steps schritte sleep schlaf gesundheit android',
  ),
  calendar(
    'Calendar import',
    AppIcons.calendarTodayOutlined,
    'connections ics kalender termine read only local copy',
  ),
  appearance(
    'Appearance',
    AppIcons.palette,
    'device theme themes dark light liquid glass legacy space design farbe modus dunkel hell',
  ),
  haptic(
    'Haptic feedback',
    AppIcons.vibrate,
    'device vibration taps haptik vibrieren',
  ),
  privacy(
    'Privacy & data',
    AppIcons.shieldCheck,
    'account data datenschutz daten konto',
  ),
  about('About MyLifeGraph', AppIcons.infoOutline, 'account app info ueber'),
  signOut('Sign out', AppIcons.logoutOutlined, 'logout abmelden');

  const _Item(this.label, this.icon, this.aliases);
  final String label, aliases;
  final IconData icon;
}

class _Hit {
  const _Hit(this.item, [this.title, this.target, this.aliases = '']);
  final _Item item;
  final String? title, target;
  final String aliases;
}

List<_Hit> _search(
  String query,
  Set<_Item> visible, {
  required bool hosted,
  required bool participation,
  required bool updates,
  required bool build,
  required bool synced,
}) {
  final terms = query
      .toLowerCase()
      .replaceAll('\u00e4', 'ae')
      .replaceAll('\u00f6', 'oe')
      .replaceAll('\u00fc', 'ue')
      .replaceAll('\u00df', 'ss')
      .split(RegExp(r'[^a-z0-9]+'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (terms.isEmpty) return [];
  bool matches(String text) => terms.every(text.toLowerCase().contains);
  final nested = <_Hit>[
    const _Hit(
      _Item.profile,
      'Account timezone',
      'timezone',
      'zeit zone zeitzone time zone',
    ),
    const _Hit(_Item.push, 'Streak reminders', 'streak', 'serie streaks'),
    const _Hit(_Item.push, 'Morning check-in', 'morning', 'morgen check in'),
    const _Hit(_Item.push, 'Evening check-in', 'evening', 'abend check in'),
    const _Hit(_Item.push, 'Before bedtime', 'sleep', 'sleep schlaf'),
    const _Hit(_Item.push, 'Important patterns', 'patterns', 'muster insights'),
    const _Hit(_Item.push, "Today's deadlines", 'deadlines', 'fristen'),
    const _Hit(_Item.push, 'Quiet hours', 'quiet', 'ruhezeiten ruhezeit'),
    if (synced) ...const [
      _Hit(_Item.banners, 'Quiet hours', 'quiet', 'ruhezeiten ruhezeit'),
      _Hit(_Item.banners, 'Weekly review', 'weekly', 'wochenrueckblick'),
      _Hit(_Item.banners, 'Recovery mode', 'recovery', 'erholung'),
      _Hit(
        _Item.banners,
        'Maximum reminders per day',
        'limit',
        'tageslimit limit',
      ),
    ],
    const _Hit(_Item.privacy, 'Export data', 'export', 'json datenexport'),
    const _Hit(_Item.privacy, 'Delete account', 'delete', 'konto loeschen'),
    if (hosted)
      const _Hit(
        _Item.privacy,
        'Pilot privacy notice',
        'notice',
        'datenschutz',
      ),
    if (participation)
      const _Hit(
        _Item.privacy,
        'Pilot confirmation (optional)',
        'participation',
        'teilnahme',
      ),
    if (build)
      const _Hit(_Item.about, 'Build identity', 'build', 'version release'),
    if (updates)
      const _Hit(
        _Item.about,
        'Updates',
        'updates',
        'apk download aktualisieren',
      ),
    const _Hit(_Item.about, 'Website', 'website', 'webseite'),
  ];
  final hits = <_Hit>[];
  for (final item in visible) {
    if (matches('${item.label} ${item.aliases}')) {
      hits.add(_Hit(item));
      continue;
    }
    for (final hit in nested) {
      if (hit.item == item &&
          matches('${hit.title} ${hit.aliases} ${item.label}')) {
        hits.add(hit);
      }
    }
  }
  return hits;
}
