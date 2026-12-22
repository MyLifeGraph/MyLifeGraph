import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import {
  existsSync, linkSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, symlinkSync,
  utimesSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { cacheKey, identity, manifest, pruneWeb, refreshWebOutput } from './web_build_cache.mjs';
import { fileDigest, localOnly, toolEnvironment, trimKernels, withBuildLock } from './local_build_storage.mjs';
import { debugArgs, emulatorArgs, gradleLauncher, main } from './local_android.mjs';

function fixture(t) {
  const root = mkdtempSync(join(tmpdir(), 'mlg-storage-'));
  t.after(() => rmSync(root, { force: true, recursive: true }));
  return root;
}

test('local debug prefers a complete binary Gradle and reuses an existing full install', t => {
  const root = fixture(t);
  const fallback = gradleLauncher(root);
  assert.match(fallback.at(-1), /gradle-wrapper\.jar$/);
  function install(name) {
    const url = `https://services.gradle.org/distributions/${name}.zip`;
    const id = BigInt('0x' + createHash('md5').update(url).digest('hex')).toString(36);
    const dist = join(root, 'wrapper', 'dists', name, id);
    const lib = join(dist, 'gradle-8.14', 'lib');
    mkdirSync(join(lib, 'agents'), {recursive:true});
    const jar = join(lib, 'gradle-gradle-cli-main-8.14.jar');
    writeFileSync(jar, '');
    writeFileSync(join(lib, 'agents', 'gradle-instrumentation-agent-8.14.jar'), '');
    return { jar, marker: join(dist, name + '.zip.ok') };
  }
  const full = install('gradle-8.14-all');
  writeFileSync(full.marker, '');
  const bin = install('gradle-8.14-bin');
  assert.equal(gradleLauncher(root).at(-1), full.jar);
  writeFileSync(bin.marker, '');
  assert.equal(gradleLauncher(root).at(-1), bin.jar);
});

test('preserve a changed writer lock even if the build action succeeds', t => {
  const root = fixture(t);
  const file = join(root, 'guard');
  assert.throws(() => withBuildLock(root, 'guard', () => writeFileSync(file, 'changed')), /lock changed/);
  assert.equal(readFileSync(file, 'utf8'), 'changed');
});

test('chunked hashes match on empty and partial final blocks for Web and Android', t => {
  const path = join(fixture(t), 'payload');
  for (const bytes of [Buffer.alloc(0), Buffer.alloc(524289, 23)]) {
    writeFileSync(path, bytes);
    for (const algorithm of ['sha256', 'sha1']) {
      assert.equal(fileDigest(path, algorithm), createHash(algorithm).update(bytes).digest('hex'));
    }
  }
});

test('Android SDK discovery does not copy secrets or Gradle overrides', () => {
  assert.deepEqual(toolEnvironment({ Path: 'bin', ANDROID_HOME: 'sdk', ANDROID_KEY_ALIAS: 'omit',
    ANDROID_KEYSTORE_PASSWORD: 'omit', SUPABASE_SERVICE_ROLE_KEY: 'omit', JAVA_TOOL_OPTIONS: 'omit',
    ORG_GRADLE_PROJECT_target: 'omit' }, ['ANDROID_HOME']),
  { Path: 'bin', ANDROID_HOME: 'sdk', FLUTTER_SUPPRESS_ANALYTICS: 'true' });
});

function kernels(root) {
  const dir = join(root, 'apps/mobile/build/test_cache/build');
  mkdirSync(dir, { recursive: true });
  return [1, 2, 3, 4].map(n => {
    const path = join(dir, String(n).repeat(32) + '.cache.dill.track.dill');
    writeFileSync(path, Buffer.from('90abcdef01020304', 'hex'));
    utimesSync(path, n, n);
    return path;
  });
}

test('older test snapshots only, with grace period, preview and repeat', t => {
  const root = fixture(t);
  const paths = kernels(root);
  const invalid = paths[0].replace('1'.repeat(32), 'a'.repeat(32));
  const unknown = paths[0] + '.bak';
  for (const name of [invalid, unknown]) {
    writeFileSync(name, 'not a kernel');
    utimesSync(name, 0, 0);
  }
  assert.equal(trimKernels(root, { now: 30000, apply: true }), 0);
  assert.equal(trimKernels(root), 16);
  assert.ok(paths.every(existsSync));
  assert.equal(trimKernels(root, { apply: true }), 16);
  assert.deepEqual(paths.map(existsSync), [false, false, true, true]);
  assert.ok(existsSync(unknown) && existsSync(invalid));
  assert.equal(trimKernels(root, { apply: true }), 0);
});

test('linked kernels, redirected ancestors and concurrent operations fail closed', t => {
  const root = fixture(t);
  const [file] = kernels(root);
  const backup = join(root, 'copy');
  linkSync(file, backup);
  assert.throws(() => trimKernels(root, { apply: true }), /ordinary/);
  assert.ok(existsSync(file));
  const other = fixture(t);
  symlinkSync(join(root, 'apps'), join(other, 'apps'), 'junction');
  assert.throws(() => trimKernels(other, { apply: true }), /Redirected/);
  assert.throws(() => withBuildLock(root, 'guard', () =>
    withBuildLock(root, 'guard', () => assert.fail())), { code: 'EEXIST' });
  assert.equal(withBuildLock(root, 'guard', () => 1), 1);
});

function cache(root, n, extra) {
  const id = identity({ commit: String(n).repeat(40), sources: 'a'.repeat(64), platform: 'linux',
    arch: 'x64', toolchain: { node: '20' }, image: ['', ''] });
  const dir = join(root, '.tools/ci-cache/web-debug', cacheKey(id));
  const web = join(dir, 'web');
  mkdirSync(join(web, 'assets'), { recursive: true });
  for (const path of ['index.html', 'flutter_bootstrap.js', 'main.dart.js', 'assets/NOTICE']) {
    writeFileSync(join(web, path), 'bundle ' + n);
  }
  if (extra) writeFileSync(join(web, extra), 'do not delete');
  const meta = join(dir, 'manifest.json');
  writeFileSync(meta, JSON.stringify({ identity: id, files: manifest(web) }));
  utimesSync(meta, n, n);
  return { id, dir, web };
}

test('web keeps the current key even on an old hit plus the newest other valid build', t => {
  const root = fixture(t);
  const [current, old, newer, latest] = [1, 2, 3, 4].map(n => cache(root, n));
  const expected = pruneWeb(root, current.id);
  assert.ok(expected > 0 && existsSync(old.dir));
  assert.equal(pruneWeb(root, current.id, true), expected);
  assert.ok(existsSync(current.dir) && existsSync(latest.dir));
  assert.ok(!existsSync(old.dir) && !existsSync(newer.dir));
  assert.equal(pruneWeb(root, current.id, true), 0);
});

test('unknown, corrupt, hardlinked and extra contents never count as rollback or get deleted', t => {
  const root = fixture(t);
  const current = cache(root, 1);
  const safe = cache(root, 2);
  const modified = cache(root, 3);
  const extra = cache(root, 4);
  const linked = cache(root, 5);
  const unknown = cache(root, 6, 'unrelated.bak');
  writeFileSync(join(modified.web, 'main.dart.js'), 'corrupt');
  writeFileSync(join(extra.dir, 'notes'), 'keep');
  linkSync(join(linked.web, 'index.html'), join(root, 'backup'));
  assert.equal(pruneWeb(root, current.id, true), 0);
  for (const item of [current, safe, modified, extra, linked, unknown]) assert.ok(existsSync(item.dir));
  assert.throws(() => pruneWeb(root, modified.id, true), /invalid/);
});

test('web refresh skips identical files, fixes stale files and protects mixed directories', t => {
  const root = fixture(t);
  const { web } = cache(root, 1);
  const out = join(root, 'build/web');
  refreshWebOutput(web, out);
  const index = join(out, 'index.html');
  utimesSync(index, 1, 1);
  const main = join(out, 'main.dart.js');
  writeFileSync(main, 'outdated');
  const old = 'assets/assets/brand/app_icon_glass_source.png';
  mkdirSync(join(out, 'assets/assets/brand'), { recursive: true });
  writeFileSync(join(out, old), 'former input');
  refreshWebOutput(web, out);
  assert.deepEqual(manifest(out), manifest(web));
  assert.equal(statSync(index).mtimeMs, 1000);
  writeFileSync(join(out, '.env'), 'user file');
  writeFileSync(join(web, 'main.dart.js'), 'new');
  assert.throws(() => refreshWebOutput(web, out), /Unrecognized/);
  assert.equal(readFileSync(main, 'utf8'), 'bundle 1');
  assert.equal(readFileSync(join(out, '.env'), 'utf8'), 'user file');
});

test('debug targets are single ABI, local only, with no release or wipe flags', () => {
  for (const target of ['arm64', 'x64']) {
    const args = debugArgs(target, true);
    assert.ok(args.includes('--offline'));
    assert.ok(args.includes('-Ptarget-platform=android-' + target));
    assert.equal(args.at(-1), ':app:assembleDebug');
  }
  for (const bad of ['--release', ':app:assembleRelease', 'android-arm,x64', 'arm']) {
    assert.throws(() => debugArgs(bad));
  }
  assert.throws(() => main(['arm64', '--release']));
  assert.deepEqual(emulatorArgs('Pixel_10_Pro'), ['-avd', 'Pixel_10_Pro', '-read-only', '-no-snapshot-save']);
  for (const bad of ['-wipe-data', '../user', '', undefined]) assert.throws(() => emulatorArgs(bad));
  for (const env of [{ CI: 'true' }, { CI_NO_CACHE: 'true' }, { GITHUB_ACTIONS: 'true' }]) {
    assert.equal(localOnly(env), false);
  }
  assert.equal(localOnly({}), true);
});
