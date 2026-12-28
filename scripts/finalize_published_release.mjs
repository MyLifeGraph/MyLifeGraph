import {execFileSync} from 'node:child_process';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {cli as localRetention} from './local_release_retention.mjs';

export function cleanupVercel(main) {
  const script = fileURLToPath(new URL('./vercel_deployment_retention.mjs', import.meta.url));
  execFileSync(process.execPath, [script, 'auto', ...(main ? [main] : [])], {stdio: 'inherit', windowsHide: true});
}

// Publishing workstation only. Other machines still use release:finalize-local.
export async function finalizePublished(args, finalize = localRetention, cleanup = cleanupVercel) {
  if (args.includes('--repo-root')) throw Error('Run from the publishing checkout');
  const result = await finalize(['finalize', ...args]);
  if (!result?.applied) throw Error('Local finalization incomplete');
  console.log(JSON.stringify(result, null, 2));
  try {
    await cleanup();
  } catch {
    throw Error('Local finalization succeeded. Vercel incomplete. Retry npm run vercel:cleanup:auto.');
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  finalizePublished(process.argv.slice(2)).catch(error => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
