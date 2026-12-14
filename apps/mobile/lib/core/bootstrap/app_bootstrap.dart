import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../time/profile_timezone.dart';

class AppBootstrap {
  const AppBootstrap._();

  static Future<void> initialize(AppConfig config) async {
    config.validateEnvironmentConfiguration();
    config.validateAiServiceConfiguration();
    config.validateSupabaseConfiguration();
    config.validatePilotParticipationConfiguration();
    config.validateAuthProtectionConfiguration();
    config.validateReleaseIdentityConfiguration();
    if (!config.isSupabaseConfigured) {
      // Local sessions only need the database on the first timezone lookup.
      return;
    }

    final initializing = Supabase.initialize(
      url: config.supabaseUrl,
      // Current SDKs keep opaque API keys in `apikey`; user session JWTs alone
      // belong in Authorization. The value may still be a legacy anon JWT
      // during the bounded staging transition.
      publishableKey: config.supabaseClientKey,
    );
    // Let SDK storage I/O start before decoding the timezone database.
    initializeProfileTimeZones();
    await initializing;
  }
}
