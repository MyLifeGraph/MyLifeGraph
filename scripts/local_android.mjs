// Local debug only. Never used by CI, signing, release or the updater.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, resolve, delimiter } from 'node:path';
import { fileURLToPath } from 'node:url';
import { checkAndroidReleaseConfig } from './check_android_release_config.mjs';
import {
  fileDigest, localDirectory, localOnly, plainFile, project, toolEnvironment, trimKernels, withBuildLock,
} from './local_build_storage.mjs';

const mobile = join(project, 'apps', 'mobile');
const android = join(mobile, 'android');
const tools = join(project, '.tools');
const home = join(tools, 'android-gradle');
const windows = process.platform === 'win32';
const exe = name => windows ? name + '.exe' : name;

export function debugArgs(target, offline = false) {
  if (!['arm64', 'x64'].includes(target)) throw new Error('Use arm64 for the phone or x64 for the emulator.');
  return ['--console=plain', ...(offline ? ['--offline'] : []), '--init-script',
    join(project, 'scripts', 'local_debug.init.gradle'), '-Ptarget-platform=android-' + target, ':app:assembleDebug'];
}

export function emulatorArgs(name) {
  if (typeof name !== 'string' || !/^[\w][\w.-]*$/.test(name)) throw new Error('Invalid emulator name.');
  return ['-avd', name, '-read-only', '-no-snapshot-save'];
}

function execute(program, args, options) {
  const result = spawnSync(program, args, { stdio: 'inherit', ...options });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error('Local command failed. No cleanup performed.');
}

export function gradleLauncher(shared) {
  // The wrapper uses base36(MD5(distribution URL)) for its directory name.
  // This is a path lookup, not an integrity check. Keep the repo's wrapper pins.
  for (const name of ['gradle-8.14-bin', 'gradle-8.14-all']) {
    const url = `https://services.gradle.org/distributions/${name}.zip`;
    const id = BigInt('0x' + createHash('md5').update(url).digest('hex')).toString(36);
    const dist = join(shared, 'wrapper', 'dists', name, id);
    const lib = join(dist, 'gradle-8.14', 'lib');
    const main = join(lib, 'gradle-gradle-cli-main-8.14.jar');
    const agent = join(lib, 'agents', 'gradle-instrumentation-agent-8.14.jar');
    if (existsSync(join(dist, name + '.zip.ok')) && existsSync(main) && existsSync(agent)) {
      return ['-javaagent:' + agent, '-jar', main];
    }
  }
  return ['-jar', join(android, 'gradle', 'wrapper', 'gradle-wrapper.jar')];
}

function build(args) {
  const localJdk = join(tools, 'android-java-home.txt');
  const jdk = process.env.JAVA_HOME_21_X64 || (existsSync(localJdk)
    ? readFileSync(localJdk, 'utf8').trim() : process.env.JAVA_HOME);
  if (!jdk || !/^JAVA_VERSION="21[."]/m.test(readFileSync(join(jdk, 'release'), 'utf8'))) {
    throw new Error('Use JDK 21 via JAVA_HOME_21_X64 or JAVA_HOME.');
  }
  if (!existsSync(join(android, 'local.properties')) ||
      !existsSync(join(mobile, '.dart_tool', 'package_config.json')) ||
      !existsSync(join(mobile, '.flutter-plugins-dependencies'))) {
    throw new Error('Configure local.properties and run flutter pub get --enforce-lockfile first.');
  }
  checkAndroidReleaseConfig();
  const shared = resolve(process.env.GRADLE_USER_HOME || join(homedir(), '.gradle'));
  const env = toolEnvironment(process.env, ['ANDROID_HOME', 'ANDROID_SDK_ROOT', 'ANDROID_USER_HOME',
    'PROGRAMFILES', 'PROGRAMFILES(X86)', 'PROGRAMDATA', 'LANG', 'USER', 'USERNAME', 'PROCESSOR_ARCHITECTURE']);
  env.JAVA_HOME = jdk;
  env.GRADLE_USER_HOME = home;
  const path = Object.keys(env).find(key => key.toLowerCase() === 'path') ?? 'PATH';
  env[path] = join(jdk, 'bin') + delimiter + (env[path] || '');
  if (shared !== home && existsSync(join(shared, 'caches', 'modules-2'))) {
    env.GRADLE_RO_DEP_CACHE = join(shared, 'caches');
  }
  const start = performance.now();
  execute(join(jdk, 'bin', exe('java')), [...gradleLauncher(shared), ...args], { cwd: android, env });
  const dir = localDirectory(mobile, 'build', 'app', 'outputs', 'flutter-apk');
  const apk = join(dir, 'app-debug.apk');
  const bytes = plainFile(apk).size;
  // Same device-install sidecar as flutter build apk, absent from raw gradlew.
  const sidecar = apk + '.sha1';
  if (existsSync(sidecar)) plainFile(sidecar);
  const sha = fileDigest(apk, 'sha1');
  if (!existsSync(sidecar) || readFileSync(sidecar, 'utf8') !== sha) {
    writeFileSync(sidecar, sha, { flag: existsSync(sidecar) ? 'w' : 'wx' });
  }
  console.log(JSON.stringify({ apk, bytes, seconds: (performance.now() - start) / 1000,
    prunedTestBytes: trimKernels(project, { apply: true }) }));
}

export function main(argv) {
  if (!localOnly()) throw new Error('Local Android tooling is disabled in CI and no-cache runs.');
  if (argv[0] === 'emulator') {
    if (argv.length !== 2) throw new Error('Specify one disposable test AVD name.');
    const sdk = process.env.ANDROID_HOME || process.env.ANDROID_SDK_ROOT ||
      (windows && process.env.LOCALAPPDATA && join(process.env.LOCALAPPDATA, 'Android', 'Sdk'));
    const emulator = sdk ? join(sdk, 'emulator', exe('emulator')) : exe('emulator');
    const args = emulatorArgs(argv[1]);
    console.log('Temporary emulator session. Changes are discarded on exit.');
    execute(emulator, args, {});
    return;
  }
  if (argv.length > 2 || (argv.length === 2 && argv[1] !== '--offline')) throw new Error('Unexpected debug options.');
  const args = debugArgs(argv[0] ?? 'arm64', argv[1] === '--offline');
  localDirectory(project, '.tools', 'android-gradle');
  mkdirSync(home, { recursive: true });
  localDirectory(project, 'apps', 'mobile', 'build', 'app', 'outputs', 'flutter-apk');
  withBuildLock(home, '.debug-build.lock', () => build(args));
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { main(process.argv.slice(2)); } catch (error) { console.error(error.message); process.exitCode = 1; }
}
