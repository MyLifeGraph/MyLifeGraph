import test from 'node:test';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {evidence} from './release_evidence.mjs';
import {cleanupBranch,waitForVercel,validateMerge} from './release_ship.mjs';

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

test('Vercel wait accepts only successful status for the merge SHA', async () => {
  let calls=0;
  const read=()=>({sha,statuses:[{context:'Vercel',state:++calls===1?'pending':'success'}]});
  await waitForVercel(sha,read,async()=>{});
  assert.equal(calls,2);
  await assert.rejects(waitForVercel(base,read),/mismatch/);
  await assert.rejects(waitForVercel(sha,()=>({sha,statuses:[{context:'Vercel',state:'failure'}]})),/failed/);
  await assert.rejects(waitForVercel(sha,()=>({sha,statuses:[]}),async()=>{}),/not confirmed/);
});

function branchFixture(opts={}) {
  const {pr}=fixture();
  const name=pr.head.ref=opts.name??'chore/cleanup',ref='refs/heads/'+name;
  let attached=true,remote=opts.remote??head,local=opts.local??head,tracking=head;
  const writes=[];
  const git=(command,...args)=>{
    switch(command) {
      case 'remote':return 'https://github.com/MyLifeGraph/MyLifeGraph.git';
      case 'status':return opts.dirty?' M file':'';
      case 'check-ref-format':return '';
      case 'rev-parse':return args[0]==='HEAD'?(attached?head:sha):args[0].endsWith('^2')?head:tree;
      case 'worktree':return opts.busy?'branch '+ref:'';
      case 'for-each-ref':{
        const id=args[1]===ref?local:tracking;
        return id?id+' '+args[1]:'';
      }
      case 'ls-remote':return remote?remote+'\t'+ref:'';
      case 'switch':attached=false;return '';
      case 'branch':
        if(args[0]==='--show-current')return attached?name:'';
        assert.deepEqual(args,['-d','--',name]);local='';break;
      case 'push':
        assert.deepEqual(args,['--no-follow-tags','--force-with-lease='+ref+':'+head,'origin',':'+ref]);
        remote='';break;
      case 'update-ref':
        assert.deepEqual(args,['--no-deref','-d','refs/remotes/origin/'+name,head]);tracking='';break;
      default:throw Error(command);
    }
    writes.push(command);
  };
  const api=path=>path==='branches/main'?{protected:true,commit:{sha}}:
    {name,commit:{sha:head},protected:opts.protected??false};
  const gh=()=>JSON.stringify(opts.open??[]);
  return {writes,go:()=>cleanupBranch(pr,sha,{git,api,gh})};
}
test('only the unchanged merged branch is removed and a retry is a no-op',()=>{
  const f=branchFixture();f.go();f.go();
  assert.deepEqual(f.writes,['push','update-ref','branch']);
  const gone=branchFixture({remote:''});gone.go();
  assert.deepEqual(gone.writes,['update-ref','branch']);
});
test('branch drift, protection, dirty files, other worktrees and open PRs block deletion',()=>{
  for(const opts of [{remote:base},{local:base},{name:'main'},{name:'production'},{protected:true},
    {busy:true},{dirty:true},{open:[{headRefName:'other',baseRefName:'chore/cleanup'}]},
    {open:[{headRefName:'chore/cleanup',baseRefName:'main'}]}]){
    const f=branchFixture(opts);
    assert.throws(f.go);
    assert.deepEqual(f.writes,[]);
  }
});
