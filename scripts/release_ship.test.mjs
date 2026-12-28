import test from 'node:test';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {evidence} from './release_evidence.mjs';
import {validateMerge} from './release_ship.mjs';

const repo = {full_name:'MyLifeGraph/MyLifeGraph'};
const [sha,head,base,tree] = ['a','b','c','d'].map(x => x.repeat(40));
const now = Date.now();
function fixture() {
  const pr = {number:42,merged:true,merged_at:new Date(now).toISOString(),state:'closed',
    base:{ref:'main',repo},head:{sha:head,ref:'feature',repo},merge_commit_sha:sha};
  const run = {id:123,created_at:pr.merged_at,head_repository:repo,head_sha:head,
    head_branch:'feature',event:'pull_request',status:'completed',conclusion:'success',
    path:'.github/workflows/ci.yml'};
  const jobs = ['Classify changed paths','Docs and visual contracts','Flutter and Android verification',
    'flutter-tests (0)','flutter-tests (1)','android','Full browser E2E',
    'Browser regression (1)','Browser regression (2)','Browser regression (3)','Browser regression (4)',
    'flutter-tests (2)','flutter-tests (3)','flutter-tests (analyze)']
    .map(name => ({name,conclusion:'success'}));
  jobs[0].steps = [{name:'Checked tree ' + tree,conclusion:'success'}];
  const api = path => path.startsWith('commits/') ? [pr] : path.includes('/runs?')
    ? {workflow_runs:[run]} : {jobs,total_count:14};
  return {pr,run,jobs,read:() => evidence({sha,head,base,tree},api,now)};
}
test('only identical merged and fully verified PR suites are eligible', () => {
  const {pr,read} = fixture();
  validateMerge(pr,sha,head);
  assert.throws(() => validateMerge(pr,base,head));
  assert.deepEqual(read(), {mobile:false,android:false,reuse_browser:true});
  for (const change of [
    f=>f.pr.merge_commit_sha=base, f=>f.pr.merged_at=null, f=>f.run.head_sha=base,
    f=>f.run.head_repository={full_name:'fork'}, f=>f.run.conclusion='failure',
    f=>f.run.created_at=new Date(now-21600000).toISOString(), f=>f.run.event='push',
    f=>f.jobs[0].steps[0].name='Checked tree '+base, f=>f.jobs.pop(),
    f=>f.jobs[1].conclusion='failure', f=>f.jobs[4].name='flutter-tests (0)',
  ]) {
    const f=fixture(); change(f);
    assert.deepEqual(f.read(), {mobile:true,android:true,reuse_browser:false});
  }
});
test('skipped or missing workers cannot be reused', () => {
  const {jobs,read}=fixture();
  for (const job of jobs.filter(j => j.name.startsWith('flutter-tests ('))) {
    job.conclusion='skipped';
    assert.deepEqual(read(),{mobile:true,android:false,reuse_browser:true});
    job.conclusion='success';
  }
  jobs[5].conclusion='skipped';
  assert.deepEqual(read(),{mobile:false,android:true,reuse_browser:true});
  jobs[5].conclusion='success';
  for (const index of [6,7,8,9,10]) {
    jobs[index].conclusion='skipped';
    assert.deepEqual(read(),{mobile:false,android:false,reuse_browser:false});
    jobs[index].conclusion='success';
  }
  jobs[2].conclusion='skipped';
  assert.deepEqual(read(),{mobile:true,android:true,reuse_browser:true});
});
test('only narrow Markdown changes skip mobile CI', () => {
  for (const [input,expected] of [['',true],['docs/foo.md',false],['README.md',false],
    ['docs/foo.md\napps/mobile/lib/main.dart',true],['docs/current-contracts.json',true]]) {
    const output=execFileSync(process.execPath,['scripts/verify_affected.mjs','--ci'],{input,encoding:'utf8'});
    assert.ok(output.includes('mobile='+expected+'\n'));
  }
});
