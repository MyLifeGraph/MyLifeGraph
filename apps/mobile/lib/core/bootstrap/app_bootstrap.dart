import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../time/profile_timezone.dart';
import 'windows_auth_storage.dart';

class AppBootstrap {
  const AppBootstrap._();

  static Future<void> initialize(
    AppConfig config, {
    bool isolatedWindowsProfile = false,
  }) async {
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
      authOptions: !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
          ? windowsAuthOptions(
              Uri.parse(config.supabaseUrl),
              isolated: isolatedWindowsProfile,
            )
          : const FlutterAuthClientOptions(),
    );
    // Let SDK storage I/O start before decoding the timezone database.
    initializeProfileTimeZones();
    await initializing;
  }
}
