import { writeFileSync } from 'node:fs';
import { hostedFlutterDefines } from '../../scripts/write_hosted_flutter_defines.mjs';

const env = process.env;
const version = env.WINDOWS_BUILD_VERSION;
if (!/^\d+\.\d+\.\d+$/.test(version) ||
    !/^sb_publishable_[A-Za-z0-9_-]+$/.test(env.SUPABASE_PUBLISHABLE_KEY) ||
    env.SUPABASE_URL !== 'https://oscrunlndfrecjilojja.supabase.co' ||
    env.AI_SERVICE_BASE_URL !== 'https://mylifegraph.duckdns.org') {
  throw new Error('Invalid Windows version or public pilot configuration.');
}
const config = hostedFlutterDefines({
  ...env,
  APP_ENV: 'pilot',
  USE_MOCK_DATA: 'false',
  COACH_SURFACE_ENABLED: 'true',
  APP_PUBLIC_ORIGIN: 'https://my-life-graph.vercel.app',
  APP_RELEASE_TAG: `main-${env.APP_BUILD_SHA}`,
  SUPABASE_ANON_KEY: '',
});
config.APP_RELEASE_TAG = `windows-v${version}`;
writeFileSync(env.WINDOWS_CLIENT_OUTPUT, JSON.stringify(config), { flag: 'wx' });
