#!/usr/bin/env node

import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const read = (path) => readFileSync(resolve(root, path), 'utf8');
const readBytes = (path) => readFileSync(resolve(root, path));

const gradleWrapperJarSha256 =
  '7d3a4ac4de1c32b59bc6a4eb8ecb8e612ccd0cf1ae1e99f66902da64df296172';
const gradleDistributionSha256 =
  'efe9a3d147d948d7528a9887fa35abcf24ca1a43ad06439996490f77569b02d1';

function requireText(source, value, label) {
  if (!source.includes(value)) {
    throw new Error(`${label} is missing ${value}.`);
  }
}

export function requireExactProperties(source, expected, label) {
  const properties = new Map();
  for (const [index, rawLine] of source.split(/\r?\n/).entries()) {
    const line = rawLine.trim();
    if (line === '' || line.startsWith('#') || line.startsWith('!')) {
      continue;
    }
    const separator = line.indexOf('=');
    if (separator <= 0) {
      throw new Error(`${label} has a malformed line ${index + 1}.`);
    }
    const key = line.slice(0, separator).trim();
    const value = line.slice(separator + 1).trim();
    if (properties.has(key)) {
      throw new Error(`${label} has duplicate property ${key}.`);
    }
    properties.set(key, value);
  }

  for (const [key, value] of Object.entries(expected)) {
    if (properties.get(key) !== value) {
      throw new Error(`${label} requires exact ${key}=${value}.`);
    }
  }
  for (const key of properties.keys()) {
    if (!Object.hasOwn(expected, key)) {
      throw new Error(`${label} has unexpected property ${key}.`);
    }
  }
}

export function requireExactJavaVersion(source, expected, label) {
  const versions = [];
  for (const [index, rawLine] of source.split(/\r?\n/).entries()) {
    if (!rawLine.trimStart().startsWith('java-version:')) {
      continue;
    }
    const match = rawLine.match(
      /^\s*java-version:\s*(?:'([^']+)'|"([^"]+)"|([A-Za-z0-9._+-]+))\s*(?:#.*)?$/,
    );
    if (!match) {
      throw new Error(
        `${label} has malformed java-version at line ${index + 1}.`,
      );
    }
    versions.push(match[1] ?? match[2] ?? match[3]);
  }
  if (versions.length !== 1) {
    throw new Error(`${label} requires exactly one active java-version.`);
  }
  if (versions[0] !== expected) {
    throw new Error(`${label} requires exact java-version ${expected}.`);
  }
}

function requireNotIgnored(source, value) {
  const activePatterns = source
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line !== '' && !line.startsWith('#'));
  if (activePatterns.includes(value)) {
    throw new Error(`Android .gitignore must track ${value}.`);
  }
}

function requireImmutableActionPins(source, label) {
  const actionRefs = [...source.matchAll(/^\s*(?:-\s*)?uses:\s*([^\s#]+)/gm)].map(
    (match) => match[1],
  );
  if (actionRefs.length === 0) {
    throw new Error(`${label} has no third-party Actions.`);
  }
  for (const actionRef of actionRefs) {
    if (!/@[0-9a-f]{40}$/.test(actionRef)) {
      throw new Error(`${label} has a mutable Action ref: ${actionRef}.`);
    }
  }
}

export function checkAndroidReleaseConfig() {
  const ignore = read('.gitignore');
  const androidIgnore = read('apps/mobile/android/.gitignore');
  const gradle = read('apps/mobile/android/app/build.gradle.kts');
  const gradleWrapperProperties = read(
    'apps/mobile/android/gradle/wrapper/gradle-wrapper.properties',
  );
  const gradleWrapperScript = read('apps/mobile/android/gradlew');
  const gradleWrapperBatch = read('apps/mobile/android/gradlew.bat');
  const gradleWrapperJar = readBytes(
    'apps/mobile/android/gradle/wrapper/gradle-wrapper.jar',
  );
  const mainManifest = read(
    'apps/mobile/android/app/src/main/AndroidManifest.xml',
  );
  const releaseManifest = read(
    'apps/mobile/android/app/src/release/AndroidManifest.xml',
  );
  const backupRules = read(
    'apps/mobile/android/app/src/main/res/xml/backup_rules.xml',
  );
  const extractionRules = read(
    'apps/mobile/android/app/src/main/res/xml/data_extraction_rules.xml',
  );
  const workflow = read('.github/workflows/pilot-release-apk.yml');
  const stagingWorkflow = read('.github/workflows/staging-debug-apk.yml');
  const ciWorkflow = read('.github/workflows/ci.yml');
  const captchaPlatform = read(
    'apps/mobile/lib/features/auth/presentation/captcha/auth_captcha_platform_native.dart',
  );
  const mobilePubspec = read('apps/mobile/pubspec.yaml');

  for (const value of [
    'apps/mobile/android/key.properties',
    'apps/mobile/android/*.jks',
    'apps/mobile/android/*.keystore',
  ]) {
    requireText(ignore, value, '.gitignore');
  }
  for (const value of ['gradle-wrapper.jar', '/gradlew', '/gradlew.bat']) {
    requireNotIgnored(androidIgnore, value);
  }
  requireExactProperties(
    gradleWrapperProperties,
    {
      distributionBase: 'GRADLE_USER_HOME',
      distributionPath: 'wrapper/dists',
      distributionSha256Sum: gradleDistributionSha256,
      distributionUrl:
        'https\\://services.gradle.org/distributions/gradle-8.14-all.zip',
      networkTimeout: '10000',
      validateDistributionUrl: 'true',
      zipStoreBase: 'GRADLE_USER_HOME',
      zipStorePath: 'wrapper/dists',
    },
    'Gradle wrapper properties',
  );
  requireText(
    gradleWrapperScript,
    '-jar "$APP_HOME/gradle/wrapper/gradle-wrapper.jar"',
    'Unix Gradle wrapper',
  );
  requireText(
    gradleWrapperBatch,
    '-jar "%APP_HOME%\\gradle\\wrapper\\gradle-wrapper.jar"',
    'Windows Gradle wrapper',
  );
  const actualGradleWrapperJarSha256 = createHash('sha256')
    .update(gradleWrapperJar)
    .digest('hex');
  if (actualGradleWrapperJarSha256 !== gradleWrapperJarSha256) {
    throw new Error(
      `Gradle wrapper JAR checksum mismatch: ${actualGradleWrapperJarSha256}.`,
    );
  }
  requireText(
    releaseManifest,
    'android:usesCleartextTraffic="false"',
    'manifest',
  );
  requireText(mainManifest, 'android:allowBackup="false"', 'main manifest');
  requireText(
    mainManifest,
    'android:fullBackupContent="@xml/backup_rules"',
    'main manifest',
  );
  requireText(
    mainManifest,
    'android:dataExtractionRules="@xml/data_extraction_rules"',
    'main manifest',
  );
  for (const domain of [
    'root',
    'file',
    'database',
    'sharedpref',
    'external',
    'device_root',
    'device_file',
    'device_database',
    'device_sharedpref',
  ]) {
    requireText(backupRules, `domain="${domain}" path="."`, 'backup rules');
    if (
      extractionRules.split(`domain="${domain}" path="."`).length - 1 !==
      2
    ) {
      throw new Error(
        `data extraction rules must exclude ${domain} from cloud and device transfer.`,
      );
    }
  }
  requireText(gradle, 'Release signing is not configured', 'Gradle guard');
  requireText(gradle, 'ANDROID_KEYSTORE_PATH', 'Gradle environment signing');
  requireText(workflow, 'tags:', 'release workflow');
  requireText(workflow, "'v*-pilot.*-rc.*'", 'release workflow');
  requireText(workflow, 'apksigner verify', 'release workflow');
  requireText(workflow, 'ANDROID_SIGNING_CERT_SHA256', 'release workflow');
  requireText(workflow, 'flutter pub get --enforce-lockfile', 'release workflow');
  requireText(workflow, 'git diff --exit-code -- pubspec.yaml pubspec.lock', 'release workflow');
  requireText(workflow, 'npm run verify:android-release', 'release workflow');
  requireText(workflow, 'flutter analyze', 'release workflow');
  requireText(workflow, 'test/app_config_environment_test.dart', 'release workflow');
  requireText(workflow, 'test/auth_recovery_test.dart', 'release workflow');
  requireText(workflow, 'test/coach_credentials_test.dart', 'release workflow');
  requireText(workflow, '"${#signer_digests[@]}" -eq 1', 'release workflow');
  requireText(workflow, 'v1.50.0/syft_1.50.0_linux_amd64.tar.gz', 'SBOM pin');
  requireText(
    workflow,
    'bf7b29ff57f06da30918266a0e1c2885a8f99784798d1bdb1628886aa015d788',
    'SBOM checksum',
  );
  requireText(workflow, 'cyclonedx-json=', 'CycloneDX SBOM');
  requireText(workflow, 'source_sbom_sha256', 'SBOM artifact identity');
  requireExactJavaVersion(ciWorkflow, '21', 'CI workflow');
  requireExactJavaVersion(workflow, '21', 'release workflow');
  for (const [source, label] of [
    [ciWorkflow, 'CI workflow'],
    [workflow, 'release workflow'],
    [stagingWorkflow, 'on-demand signed APK workflow'],
  ]) {
    requireText(source, 'packages: platform-tools', label);
  }
  for (const source of [workflow, stagingWorkflow]) {
    requireText(source,
      'FIREBASE_ANDROID_CONFIG_BASE64: ${{ secrets.FIREBASE_ANDROID_CONFIG_BASE64 }}',
      'signed APK Firebase configuration');
    requireText(source, 'test -n "$FIREBASE_ANDROID_CONFIG_BASE64"',
      'signed APK Firebase configuration guard');
  }
  requireText(
    stagingWorkflow,
    'workflow_dispatch:',
    'pilot debug APK workflow',
  );
  requireText(
    stagingWorkflow,
    'environment: pilot-release',
    'pilot debug APK workflow',
  );
  requireText(
    stagingWorkflow,
    'PILOT_SUPABASE_PROJECT_REF: ${{ vars.PILOT_SUPABASE_PROJECT_REF }}',
    'pilot debug APK workflow',
  );
  requireExactJavaVersion(stagingWorkflow, '21', 'pilot debug APK workflow');
  requireImmutableActionPins(workflow, 'release workflow');
  requireImmutableActionPins(stagingWorkflow, 'pilot debug APK workflow');
  for (const value of [
    "if: github.ref == 'refs/heads/main'", 'fetch-depth: 0',
    'flutter build apk --release', 'flutter pub get --enforce-lockfile',
    'ANDROID_KEYSTORE_BASE64', 'ANDROID_KEYSTORE_PASSWORD',
    'ANDROID_KEY_ALIAS', 'ANDROID_KEY_PASSWORD', 'ANDROID_SIGNING_CERT_SHA256',
    'apksigner verify', '"${#signer_digests[@]}" -eq 1',
    'git rev-list --first-parent --count HEAD',
    'APP_RELEASE_TAG: main-${{ github.sha }}', 'if: always()',
    'MyLifeGraph-Pilot-Signed-', 'SHA256SUMS',
  ]) requireText(stagingWorkflow, value, 'on-demand signed APK workflow');
  if (stagingWorkflow.includes('flutter build apk --debug') ||
      /^  (?:push|pull_request(?:_target)?|schedule|workflow_run):/m.test(stagingWorkflow)) {
    throw new Error('Test signing requires manual dispatch on main and a release build.');
  }
  requireText(workflow, 'git rev-list --first-parent --count HEAD', 'tagged version sequence');
  requireText(workflow, 'git rev-list --first-parent origin/main | grep -Fx "$GITHUB_SHA" > /dev/null', 'tagged main history guard');
  requireText(
    mobilePubspec,
    'webview_flutter_android: 4.14.0',
    'Turnstile Android dependency',
  );
  requireText(
    captchaPlatform,
    'setAcceptThirdPartyCookies(',
    'Turnstile Android WebView',
  );
  requireText(
    captchaPlatform,
    'AndroidWebViewController',
    'Turnstile Android WebView',
  );
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  try {
    checkAndroidReleaseConfig();
    console.log('Android release configuration is fail-closed and secret-free.');
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
  }
}
