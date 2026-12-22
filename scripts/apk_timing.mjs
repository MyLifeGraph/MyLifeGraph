// Report only fixed labels and numeric timings. Never dump a build file or env.
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

export function compileTimes({ targets }) {
  const values = name => targets
    .filter(t => t.name === name && t.succeeded === true && t.skipped === false &&
      Number.isSafeInteger(t.elapsedMilliseconds) && t.elapsedMilliseconds >= 0)
    .map(t => t.elapsedMilliseconds);
  const kernel = values('kernel_snapshot_program');
  const aot = values('android_aot');
  if (kernel.length !== 1 || !aot.length) return null;
  // ABI compilers overlap. Summing them would overstate elapsed time.
  return { kernelMs: kernel[0], aotCount: aot.length, longestAotMs: Math.max(...aot) };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let times;
  try {
    const file = join(process.env.RUNNER_TEMP, 'flutter-apk-timing.json');
    times = compileTimes(JSON.parse(readFileSync(file, 'utf8')));
  } catch {
    // Diagnostic data is optional. The independent build and signer gates are mandatory.
  }
  console.log('Flutter APK timing', times ?? 'unavailable');
}
