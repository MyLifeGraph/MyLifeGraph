#!/usr/bin/env node
// Only the credential-free verification bundle is reusable. Never used for releases.
import { createHash } from 'node:crypto';
import { execFileSync, spawnSync } from 'node:child_process';
import {
  cpSync, existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, readdirSync,
  renameSync, rmdirSync, rmSync, unlinkSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { fileDigest, localDirectory, localOnly, plainFile, toolEnvironment, withBuildLock } from './local_build_storage.mjs';

export const buildArgs = ['build', 'web', '--debug', '--no-wasm-dry-run', '--no-pub'];
const schema = 'verification-web-cache-v1';
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const digest = value => createHash('sha256').update(value).digest('hex');

export function cleanEnvironment(env) {
  return { ...toolEnvironment(env), CI: 'true', LANG: 'C.UTF-8', TZ: 'UTC' };
}

export function filesUnder(directory, prefix = '') {
  return readdirSync(directory).sort().flatMap(name => {
    const path = join(directory, name), rel = prefix + name, stat = lstatSync(path);
    if (stat.isSymbolicLink() || (stat.isFile() ? stat.nlink !== 1 : !stat.isDirectory())) {
      throw new Error('Cache/source links and special files are not supported.');
    }
    return stat.isDirectory() ? filesUnder(path, rel + '/') : [rel];
  });
}

export function manifest(directory) {
  if (lstatSync(directory).isSymbolicLink()) throw new Error('Cache root cannot be a link.');
  return Object.fromEntries(filesUnder(directory).map(name => [name, fileDigest(join(directory, name))]));
}

export function identity({ commit, sources, toolchain, platform, arch, image, args = buildArgs }) {
  return { schema, commit, sources, toolchain, platform, arch, image, args };
}
export const cacheKey = value => digest(JSON.stringify(value));

export function validEntry(entry, expected) {
  try {
    if (lstatSync(entry).isSymbolicLink()) return false;
    const metaPath = join(entry, 'manifest.json');
    if (plainFile(metaPath).size > 2 ** 20) return false;
    const meta = JSON.parse(readFileSync(metaPath, 'utf8'));
    if (JSON.stringify(meta.identity) !== JSON.stringify(expected)) return false;
    const actual = manifest(join(entry, 'web'));
    return ['index.html', 'flutter_bootstrap.js', 'main.dart.js'].every(k => actual[k]) &&
      JSON.stringify(actual) === JSON.stringify(meta.files);
  } catch { return false; }
}

// Called under the web writer lock, after the current result has succeeded.
// Only the exact, hash-verified generated file set is eligible for eviction.
function reviewedWebEntry(dir, name, allowed) {
  try {
    const entry = localDirectory(dir, name);
    if (!entry || readdirSync(entry).sort().join('|') !== 'manifest.json|web') return;
    const metaPath = join(entry, 'manifest.json');
    const info = plainFile(metaPath);
    if (info.size > 2 ** 20) return;
    const meta = JSON.parse(readFileSync(metaPath, 'utf8'));
    const id = meta.identity;
    if (id.schema !== schema || !/^[0-9a-f]{40}$/.test(id.commit) ||
        !/^[0-9a-f]{64}$/.test(id.sources) || cacheKey(id) !== name ||
        JSON.stringify(id.args) !== JSON.stringify(buildArgs) ||
        Object.keys(meta).sort().join('|') !== 'files|identity') return;
    const files = Object.keys(meta.files);
    if (files.some(file => !allowed.has(file) || !/^[\w.\/-]+$/.test(file)) || !validEntry(entry, id)) return;
    const paths = [...files.map(f => 'web/' + f), 'manifest.json'];
    const bytes = paths.reduce((sum, p) => sum + plainFile(join(entry, p)).size, 0);
    return { name, time: info.mtimeMs, bytes, paths, hash: digest(JSON.stringify(meta)) };
  } catch { return undefined; }
}

export function pruneWeb(root, current, apply = false) {
  const cache = localDirectory(root, '.tools', 'ci-cache', 'web-debug');
  if (!cache) throw new Error('Missing verification cache.');
  const key = cacheKey(current);
  const entry = localDirectory(cache, key);
  if (!entry || !validEntry(entry, current)) throw new Error('Current verification build invalid.');
  const allowed = new Set([...filesUnder(join(entry, 'web')), ...retiredBrandFiles]);
  if (!reviewedWebEntry(cache, key, allowed)) throw new Error('Unsafe verification cache.');
  const plan = () => readdirSync(cache).filter(n => n !== key && /^[0-9a-f]{64}$/.test(n))
    .map(name => reviewedWebEntry(cache, name, allowed)).filter(Boolean)
    .sort((a, b) => b.time - a.time || a.name.localeCompare(b.name)).slice(1);
  const preview = plan();
  const bytes = preview.reduce((n, item) => n + item.bytes, 0);
  if (!bytes) return 0;
  console.log(JSON.stringify({ preview: 'web-debug', bytes, keys: preview.map(item => item.name) }));
  if (!apply) return bytes;
  if (localDirectory(root, '.tools', 'ci-cache', 'web-debug') !== cache ||
      !reviewedWebEntry(cache, key, allowed) || JSON.stringify(plan()) !== JSON.stringify(preview)) {
    throw new Error('Web cache changed during cleanup.');
  }
  for (const item of preview) {
    const dirs = new Set();
    for (const rel of item.paths) {
      const parts = rel.split('/');
      const file = parts.pop();
      const parent = localDirectory(root, '.tools', 'ci-cache', 'web-debug', item.name, ...parts);
      const path = join(parent, file);
      plainFile(path);
      unlinkSync(path);
      for (let i = 0; i <= parts.length; i++) dirs.add(join(cache, item.name, ...parts.slice(0, i)));
    }
    for (const dir of [...dirs].sort((a, b) => b.length - a.length)) {
      if (!readdirSync(dir).length) rmdirSync(dir);
    }
  }
  return bytes;
}

const retiredBrandFiles = [
  'assets/assets/brand/app_icon_glass_source.png',
  'assets/assets/brand/WEBSITE-MARKS.md',
];

// Update only recognized build outputs. Refuse mixed folders, and avoid
// rewriting unchanged files (including CanvasKit) on a cache hit.
export function refreshWebOutput(payload, output) {
  const expected = manifest(payload);
  const actual = existsSync(output) ? manifest(output) : {};
  const obsolete = Object.keys(actual).filter(name => !Object.hasOwn(expected, name));
  if (obsolete.some(name => !retiredBrandFiles.includes(name))) {
    throw new Error('Unrecognized files in build/web. Review before replacing this output.');
  }
  for (const [name, hash] of Object.entries(expected)) {
    if (actual[name] === hash) continue;
    const path = join(output, name);
    mkdirSync(dirname(path), { recursive: true });
    cpSync(join(payload, name), path);
    if (fileDigest(path) !== hash) throw new Error('Web output copy failed verification.');
  }
  for (const name of obsolete) {
    const path = join(output, name);
    if (fileDigest(path) !== actual[name]) throw new Error('Web output changed during copy.');
    unlinkSync(path);
  }
}

function git(...args) {
  return execFileSync('git', args, { cwd: root, encoding: 'utf8', maxBuffer: 32 * 1024 * 1024 }).trimEnd();
}
function flutter(args, cwd, env, capture = false) {
  const binary = process.env.FLUTTER_BIN || 'flutter';
  // Windows batch launcher requires cmd; arguments here are fixed, never secret/user values.
  if (/["\r\n&|<>^%!]/.test(binary)) throw new Error('Unsafe Flutter executable path.');
  const result = process.platform === 'win32'
    ? spawnSync(process.env.ComSpec || 'cmd.exe', ['/d', '/s', '/c', `""${binary}" --no-version-check ${args.join(' ')}"`],
      { cwd, env, windowsVerbatimArguments: true, encoding: 'utf8', stdio: capture ? 'pipe' : 'inherit', maxBuffer: 16 * 1024 * 1024 })
    : spawnSync(binary, ['--no-version-check', ...args],
      { cwd, env, encoding: 'utf8', stdio: capture ? 'pipe' : 'inherit', maxBuffer: 16 * 1024 * 1024 });
  if (result.error || result.status !== 0) throw new Error(`Flutter ${args[0]} failed; no cached success recorded.`);
  return result.stdout;
}

function sourceSnapshot() {
  // All tracked/non-ignored app and build-tool inputs. Deletions are hashed too.
  const paths = [...new Set(git('ls-files', '-z', '--cached', '--others', '--exclude-standard',
    '--', 'apps/mobile', 'scripts', '.github', 'package.json', 'package-lock.json', '.gitattributes')
    .split('\0').filter(Boolean))].sort();
  const records = paths.map(name => {
    if (name.split('/').some(part => part === '..') || /(?:^|\/)(?:\.env(?:\..*)?|key\.properties|google-services\.json)$|\.(?:jks|keystore|p12|pfx)$/i.test(name)) {
      throw new Error('Private configuration must not be a tracked build input.');
    }
    const path = join(root, name);
    if (!existsSync(path)) return [name, null];
    if (!lstatSync(path).isFile() || lstatSync(path).isSymbolicLink()) throw new Error('Only ordinary build inputs are supported.');
    return [name, digest(readFileSync(path))];
  });
  return { records, hash: digest(JSON.stringify(records)) };
}

export function run(argv = process.argv.slice(2)) {
  if (argv.some(a => !['--key', '--no-cache'].includes(a))) throw new Error('Use --key or --no-cache only.');
  const started = performance.now();
  const disabled = argv.includes('--no-cache') || process.env.CI_NO_CACHE === 'true';
  const env = cleanEnvironment(process.env);
  const runtime = JSON.parse(flutter(['--version', '--machine'], root, env, true));
  for (const field of ['frameworkVersion', 'frameworkRevision', 'engineRevision', 'dartSdkVersion']) {
    if (!runtime[field]) throw new Error(`Missing toolchain identity: ${field}`);
  }
  const snapshot = sourceSnapshot();
  const current = identity({ commit: git('rev-parse', 'HEAD'), sources: snapshot.hash,
    toolchain: { flutter: runtime.frameworkVersion, framework: runtime.frameworkRevision,
      engine: runtime.engineRevision, dart: runtime.dartSdkVersion, node: process.version },
    platform: process.platform, arch: process.arch,
    image: [process.env.ImageOS || '', process.env.ImageVersion || ''] });
  if (process.env.GITHUB_ACTIONS === 'true' && current.commit !== process.env.GITHUB_SHA) {
    throw new Error('Checkout differs from the workflow commit.');
  }
  const key = cacheKey(current);
  if (argv.includes('--key')) { console.log(`key=${key}`); return; }
  const cacheRoot = join(root, '.tools', 'ci-cache', 'web-debug');
  const entry = join(cacheRoot, key);
  const output = join(root, 'apps', 'mobile', 'build', 'web');
  localDirectory(root, '.tools', 'ci-cache', 'web-debug');
  localDirectory(root, 'apps', 'mobile', 'build', 'web');
  const build = () => buildWeb({ cacheRoot, current, disabled, entry, env, key, output, snapshot, started });
  if (!disabled && localOnly()) {
    mkdirSync(cacheRoot, { recursive: true });
    return withBuildLock(cacheRoot, '.writer.lock', build);
  }
  return build();
}

function buildWeb({ cacheRoot, current, disabled, entry, env, key, output, snapshot, started }) {
  const hit = !disabled && validEntry(entry, current);
  let buildRoot;
  try {
    let payload = join(entry, 'web');
    if (!hit) {
      // Fresh generated build state on every miss; never consumes local signing files.
      buildRoot = mkdtempSync(join(tmpdir(), 'mlg-web-check-'));
      for (const [name, hash] of snapshot.records) {
        if (hash === null || !name.startsWith('apps/mobile/')) continue;
        const dest = join(buildRoot, name);
        mkdirSync(dirname(dest), { recursive: true });
        cpSync(join(root, name), dest);
      }
      const mobile = join(buildRoot, 'apps', 'mobile');
      const buildEnv = disabled ? { ...env, PUB_CACHE: join(buildRoot, 'pub-cache') } : env;
      flutter(['pub', 'get', '--enforce-lockfile'], mobile, buildEnv);
      flutter(buildArgs, mobile, buildEnv);
      payload = join(mobile, 'build', 'web');
      const files = manifest(payload);
      if (!['index.html', 'flutter_bootstrap.js', 'main.dart.js'].every(k => files[k])) {
        throw new Error('Incomplete web build.');
      }
      if (sourceSnapshot().hash !== snapshot.hash) throw new Error('Sources changed while building; retry.');
      if (!disabled && !lstatSync(entry, { throwIfNoEntry: false })) {
        mkdirSync(cacheRoot, { recursive: true });
        const pending = mkdtempSync(join(cacheRoot, '.pending-'));
        try {
          cpSync(payload, join(pending, 'web'), { recursive: true });
          writeFileSync(join(pending, 'manifest.json'), JSON.stringify({ identity: current, files }));
          if (!validEntry(pending, current)) throw new Error('Build cache failed integrity validation.');
          // Never erase a corrupt or unexpected entry, even under the same key.
          renameSync(pending, entry);
          payload = join(entry, 'web');
        } finally { rmSync(pending, { recursive: true, force: true }); }
      }
    }
    localDirectory(root, 'apps', 'mobile', 'build', 'web');
    refreshWebOutput(payload, output);
    const prunedWebBytes = !disabled && localOnly() && payload === join(entry, 'web')
      ? pruneWeb(root, current, true) : 0;
    const result = { cache: disabled ? 'disabled' : hit ? 'hit' : 'miss', key,
      seconds: Number(((performance.now() - started) / 1000).toFixed(2)), commit: current.commit, prunedWebBytes };
    console.log(JSON.stringify(result));
    return result;
  } finally {
    if (buildRoot) rmSync(buildRoot, { recursive: true, force: true });
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { run(); } catch (error) { console.error(error.message); process.exitCode = 1; }
}
