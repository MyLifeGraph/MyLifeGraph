import 'package:supabase_flutter/supabase_flutter.dart';

Future<bool> launchGoogleOAuth(SupabaseClient client, String redirectTo) =>
    client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: redirectTo);
