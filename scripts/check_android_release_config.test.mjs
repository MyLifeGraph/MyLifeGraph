import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { compileTimes } from './apk_timing.mjs';
import test from 'node:test';

import {
  checkAndroidReleaseConfig,
  requireExactJavaVersion,
  requireExactProperties,
} from './check_android_release_config.mjs';

test('Android release configuration check passes for the repository', () => {
  assert.doesNotThrow(() => checkAndroidReleaseConfig());
});

test('blocking notification artwork decodes a PNG, not adaptive launcher XML', () => {
  const source = readFileSync(new URL(
    '../apps/mobile/android/app/src/main/kotlin/com/mylifegraph/app/BlockingTimerNotifications.kt',
    import.meta.url,
  ), 'utf8');
  assert.match(source,
    /BitmapFactory\.decodeResource\(\s*context\.resources,\s*R\.drawable\.app_launcher_art\s*\)/);
  const artwork = readFileSync(new URL(
    '../apps/mobile/android/app/src/main/res/drawable-nodpi/app_launcher_art.png',
    import.meta.url,
  ));
  assert.deepEqual(artwork.subarray(0, 8),
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
});

test('both signed jobs finish Gradle preparation before any signing inputs', () => {
  const order = [
    'flutter pub get --enforce-lockfile', 'npm run verify:android-release',
    './gradlew --parallel --quiet help) &', 'gradle_pid=$!', 'flutter analyze --no-pub',
    'flutter test --no-pub', 'wait "$gradle_pid"', 'secrets.ANDROID_KEYSTORE_BASE64',
    'flutter build apk --release --no-pub', 'apksigner verify', 'actions/upload-artifact@',
  ];
  for (const file of ['pilot-release-apk.yml', 'staging-debug-apk.yml']) {
    const source = readFileSync(new URL(`../.github/workflows/${file}`, import.meta.url), 'utf8');
    let previous = -1;
    for (const token of order) {
      const position = source.indexOf(token);
      assert.ok(position > previous, token);
      previous = position;
    }
    assert.doesNotMatch(source, /--split-per-abi|--target-platform|--no-shrink|--no-tree-shake-icons/);
  }
});

test('timings exclude failed, skipped and unrelated targets and do not add overlapping ABIs', () => {
  const aot = {name:'android_aot', elapsedMilliseconds:27, skipped:false, succeeded:true};
  const kernel = {...aot, name:'kernel_snapshot_program', elapsedMilliseconds:20};
  assert.deepEqual(compileTimes({targets:[
    kernel, aot, {...aot, elapsedMilliseconds:40}, {...aot, elapsedMilliseconds:31},
    {...aot, elapsedMilliseconds:500, skipped:true}, {...aot, elapsedMilliseconds:600, succeeded:false},
    {...aot, elapsedMilliseconds:'private'}, {...aot, name:'other', elapsedMilliseconds:900},
  ]}), {kernelMs:20, aotCount:3, longestAotMs:40});
  assert.equal(compileTimes({targets:[aot]}), null);
  assert.equal(compileTimes({targets:[kernel]}), null);
});

const expectedWrapperProperties = {
  distributionSha256Sum: 'official-sha',
  distributionUrl: 'https\\://services.gradle.org/distributions/gradle.zip',
};

test('wrapper properties require unique active exact values', () => {
  assert.doesNotThrow(() =>
    requireExactProperties(
      [
        'distributionSha256Sum=official-sha',
        'distributionUrl=https\\://services.gradle.org/distributions/gradle.zip',
      ].join('\n'),
      expectedWrapperProperties,
      'test wrapper',
    ),
  );
  assert.throws(
    () =>
      requireExactProperties(
        [
          '# distributionSha256Sum=official-sha',
          'distributionSha256Sum=wrong-sha',
          'distributionUrl=https\\://services.gradle.org/distributions/gradle.zip',
        ].join('\n'),
        expectedWrapperProperties,
        'test wrapper',
      ),
    /requires exact distributionSha256Sum=official-sha/,
  );
  assert.throws(
    () =>
      requireExactProperties(
        [
          'distributionSha256Sum=official-sha',
          'distributionSha256Sum=wrong-sha',
          'distributionUrl=https\\://services.gradle.org/distributions/gradle.zip',
        ].join('\n'),
        expectedWrapperProperties,
        'test wrapper',
      ),
    /duplicate property distributionSha256Sum/,
  );
  assert.throws(
    () =>
      requireExactProperties(
        [
          'distributionSha256Sum=official-sha',
          'distributionUrl=https\\://services.gradle.org/distributions/gradle.zip',
          'validateDistributionUrl=false',
        ].join('\n'),
        expectedWrapperProperties,
        'test wrapper',
      ),
    /unexpected property validateDistributionUrl/,
  );
});

test('Android workflows require one exact Java 21 toolchain', () => {
  assert.doesNotThrow(() =>
    requireExactJavaVersion("java-version: '21'", '21', 'test workflow'),
  );
  assert.throws(
    () => requireExactJavaVersion("java-version: '17'", '21', 'test workflow'),
    /requires exact java-version 21/,
  );
  assert.throws(
    () =>
      requireExactJavaVersion(
        "java-version: '21'\njava-version: '21'",
        '21',
        'test workflow',
      ),
    /requires exactly one active java-version/,
  );
  assert.throws(
    () => requireExactJavaVersion('java-version: ${JAVA}', '21', 'test workflow'),
    /malformed java-version/,
  );
});
