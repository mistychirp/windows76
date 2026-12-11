#!/usr/bin/env -S python3 -I
"""M6.2-A fixed scratch-servicing request/response metadata; no executor."""
import argparse
import importlib.util
import json
from pathlib import Path
import re
import sys

sys.dont_write_bytecode=True
REPO=Path(__file__).resolve().parent.parent
spec=importlib.util.spec_from_file_location('readonly_builder',REPO/'tools/image-builder.py')
b=importlib.util.module_from_spec(spec);spec.loader.exec_module(b)
ACCEPTED_LOCK='a3714b60291615cc5db3cb9ec15af9115db6e581d69cc415b121f2b42274e16f'
OPERATION_SET='win7-m29-offline-scratch-v1'


def policy():return b.decode_json(b.read_text(REPO/'tools/image-builder-policy.json'))


def request_for(lock, environment_pin=None):
    b.require(environment_pin is None or hexpin(environment_pin), 'worker environment pin must be actual lowercase SHA256 or null')
    p=policy()
    return {'schema':'w76-servicing-request/1','operation_set':OPERATION_SET,
        'profile':p['profile']['profile'],'input_lock_sha256':ACCEPTED_LOCK,
        'source':dict(p['wims']['install'],source_index=4,output_index=1,compression='max'),
        'packages':[dict(s,order=i+1,msu_sha256=lock['inputs']['msu-'+s['kb'].lower()]['sha256'])
                    for i,s in enumerate(p['servicing'])],
        'workspace':{'filesystem':'NTFS','fresh':True,'min_free_bytes':32*1024**3},
        'worker_environment_sha256':environment_pin,'execution_authorized':False,
        'scope':'scratch OS baseline only; no DP0/engine seed, ISO, VM, finalization or deployment'}


def validate_request(obj, lock, environment_pin=None):
    b.require(b.canonical(obj)==b.canonical(request_for(lock, environment_pin)), 'fixed request drift/unknown fields/hooks/authorization')


def operations(request):
    ops=[]
    def add(id,tool,argv,check):
        ops.append({'id':id,'tool':tool,'argv':argv,'expected':check,'status':'NOT RUN','execute':False})
    def dism(id,argv,check):
        # Symbolic paths are not user-supplied commands; no execution API exists.
        add(id,'native-dism',['/English',*argv,'/ScratchDir:{scratch}',
                            '/LogPath:{logs}/'+id+'.dism.log'],check)
    add('preflight','review',['worker identity and signatures','NTFS/free-space/freshness','no pre-existing mounts'],
        'pinned reviewed Windows10 environment; separate run authorization; all paths owned and quiescent')
    add('hash-source-before','sha256',['{inputs}/install.wim'],'exact accepted source hash/bytes')
    dism('source-index',['/Get-WimInfo','/WimFile:{inputs}/install.wim','/Index:4'],'Ultimate AMD64 en-US SP1; never edition fallback')
    add('copy-source','independent-copy',['{inputs}/install.wim','{workspace}/source/install.wim'],
        'fresh copy; no hardlink/reparse; exact source hash')
    dism('export',['/Export-Image','/SourceImageFile:{workspace}/source/install.wim','/SourceIndex:4',
                   '/DestinationImageFile:{workspace}/candidate.wim','/Compress:max','/CheckIntegrity'],
         'exit0; new non-solid LZX WIM; sole image index1')
    dism('export-inventory',['/Get-WimInfo','/WimFile:{workspace}/candidate.wim'],'exactly one Ultimate AMD64 en-US image')
    dism('mount',['/Mount-Image','/ImageFile:{workspace}/candidate.wim','/Index:1','/MountDir:{mount}','/CheckIntegrity'],
         'fresh NTFS mount/scratch, correct image; stop on any unrecognized state')
    for pkg in request['packages']:
        kb=pkg['kb']
        add('cab-'+kb,'verified-cab-selection',['{inputs}/'+kb+'.msu',pkg['msu_sha256'],pkg['cab_sha256']],
            'extract only into fresh owned directory; select exactly one original servicing CAB by accepted hash; never WSUSSCAN')
        dism('before-'+kb,['/Image:{mount}','/Get-Packages','/Format:List'],'retain complete pre-operation inventory')
        dism('add-'+kb,['/Image:{mount}','/Add-Package','/PackagePath:{cabs}/'+kb+'/servicing.cab','/NoRestart'],
             'exit0 or3010 recorded; 3010/pending is not baseline PASS; no automatic boot/retry')
        dism('after-'+kb,['/Image:{mount}','/Get-Packages','/Format:List'],'retain complete post-operation inventory and pending/supersedence delta')
        dism('primary-'+kb,['/Image:{mount}','/Get-PackageInfo','/PackageName:'+pkg['primary_identity']],
             'record actual primary state; Installed vs Install Pending vs Superseded; no alternate identity')
    dism('commit',['/Unmount-Image','/MountDir:{mount}','/Commit','/CheckIntegrity'],'only after reviewed states; preserve pending findings; no fabricated finalization')
    dism('committed-inventory',['/Get-WimInfo','/WimFile:{workspace}/candidate.wim'],'index/count/architecture/language retained')
    dism('reopen',['/Mount-Image','/ImageFile:{workspace}/candidate.wim','/Index:1','/MountDir:{verify_mount}','/ReadOnly','/CheckIntegrity'],
         'fresh verification directory; reopen committed image independently')
    dism('reopened-packages',['/Image:{verify_mount}','/Get-Packages','/Format:List'],'complete independent committed inventory')
    for pkg in request['packages']:
        dism('reopened-'+pkg['kb'],['/Image:{verify_mount}','/Get-PackageInfo','/PackageName:'+pkg['primary_identity']],
             'actual final primary state; runtime CurrentState112 remains a separate booted acceptance gate')
    dism('close-readonly',['/Unmount-Image','/MountDir:{verify_mount}','/Discard'],'no changes to readonly image')
    dism('mount-inventory',['/Get-MountedWimInfo'],'no remaining mounts; never global cleanup of other images')
    add('hash-source-after','sha256',['{inputs}/install.wim'],'unchanged original source bytes/hash; Linux also rehashes original ISO')
    add('hash-candidate','sha256',['{workspace}/candidate.wim'],'record real output hash/bytes; no boot/runtime acceptance inferred')
    return ops


def template(request):
    return {'schema':'w76-servicing-response/1','request_sha256':b.sha(b.canonical(request)),
        'worker_environment_sha256':None,'outcome':'NOT RUN','source_before_sha256':None,
        'source_after_sha256':None,'output_wim_sha256':None,'mounted_images_remaining':None,
        'finalization':'NOT RUN','runtime_acceptance':'NOT RUN','recovery':'none',
        'operations':[{'id':op['id'],'status':'NOT RUN','exit_code':None,'log_refs':[]} for op in operations(request)],
        'packages':[{'kb':p['kb'],'identity':p['primary_identity'],'state':'NOT RUN'} for p in request['packages']],
        'artifacts':[]}


def hexpin(value):return isinstance(value,str) and re.fullmatch('[0-9a-f]{64}',value) is not None


def validate_response(obj,request,evidence):
    expected=template(request)
    b.require(isinstance(obj,dict) and set(obj)==set(expected) and obj['schema']==expected['schema'] and
              obj['request_sha256']==expected['request_sha256'],'response schema/request drift')
    b.require(obj['outcome'] in ('NOT RUN','FAIL','BLOCKED','CANDIDATE','FINALIZATION REQUIRED') and
              obj['runtime_acceptance']=='NOT RUN' and obj['finalization'] in ('NOT RUN','REQUIRED','NOT REQUIRED') and
              obj['recovery'] in ('none','owned-discard','manual-review'),'unsupported outcome/acceptance/recovery')
    for k in ('worker_environment_sha256','source_before_sha256','source_after_sha256','output_wim_sha256'):
        b.require(obj[k] is None or hexpin(obj[k]),'invalid response hash')
    b.require(obj['mounted_images_remaining'] is None or type(obj['mounted_images_remaining']) is int and
              obj['mounted_images_remaining']>=0,'invalid mounted-image count')
    b.require(isinstance(obj['artifacts'],list) and len(obj['artifacts'])<=1024,'artifact array/limit')
    ids=set();names=set()
    for artifact in obj['artifacts']:
        b.require(isinstance(artifact,dict) and set(artifact)=={'id','path','bytes','sha256'},'artifact keys')
        b.require(isinstance(artifact['id'],str) and artifact['id'] not in ids,'duplicate artifact ID')
        b.relative(artifact['path']);key=artifact['path'].casefold()
        b.require(key not in names and type(artifact['bytes']) is int and artifact['bytes']>=0 and hexpin(artifact['sha256']), 'artifact alias/type')
        ids.add(artifact['id']);names.add(key)
        b.file_hash(evidence/artifact['path'],artifact)
    rows=obj['operations'];b.require(isinstance(rows,list) and len(rows)==len(expected['operations']),'operation count')
    stopped=False;started=False
    for row,base in zip(rows,expected['operations']):
        b.require(isinstance(row,dict) and set(row)==set(base) and row['id']==base['id'],'operation ID/order/keys drift')
        b.require(row['status'] in ('PASS','FAIL','BLOCKED','NOT RUN') and isinstance(row['log_refs'],list) and
                  all(isinstance(x,str) and x in ids for x in row['log_refs']), 'operation status/log refs')
        if row['status']=='NOT RUN':
            b.require(row['exit_code'] is None and not row['log_refs'],'unrun operation has result');stopped=True
        else:
            diagnostic=row['id'].startswith(('after-','primary-')) or row['id'] in ('mount-inventory','hash-source-after')
            b.require(not stopped or diagnostic,'mutating/non-diagnostic operation after stop/gap');started=True
            b.require(type(row['exit_code']) is int and row['log_refs'],'executed operation needs exit and hashed evidence')
            if row['status']=='PASS':b.require(row['exit_code']==0,'nonzero cannot PASS')
            if row['status'] in ('FAIL','BLOCKED'):stopped=True
    b.require(isinstance(obj['packages'],list) and len(obj['packages'])==7,'package count')
    for row,base in zip(obj['packages'],expected['packages']):
        b.require(isinstance(row,dict) and set(row)==set(base) and row['kb']==base['kb'] and row['identity']==base['identity'] and
                  row['state'] in ('NOT RUN','Installed','Install Pending','Superseded','Absent','Unknown'),'package identity/order/state')
    if not started:
        b.require(obj==expected,'NOT RUN template cannot claim results');return 'NOT RUN'
    b.require(hexpin(request['worker_environment_sha256']) and obj['worker_environment_sha256']==request['worker_environment_sha256'],
              'executed response requires independently pinned matching worker identity')
    b.require(obj['outcome']!='NOT RUN','executed response cannot be NOT RUN')
    if obj['outcome'] in ('CANDIDATE','FINALIZATION REQUIRED'):
        b.require(all(r['status']=='PASS' for r in rows),'candidate requires complete zero-exit operation evidence')
        b.require(obj['source_before_sha256']==request['source']['sha256']==obj['source_after_sha256'] and
                  obj['mounted_images_remaining']==0 and hexpin(obj['output_wim_sha256']), 'candidate source/mount/output evidence missing')
        allowed={'Installed'} if obj['outcome']=='CANDIDATE' else {'Installed','Install Pending'}
        b.require(all(p['state'] in allowed for p in obj['packages']), 'superseded/absent/unverified primary is not baseline candidate')
        b.require(obj['finalization']==('NOT REQUIRED' if obj['outcome']=='CANDIDATE' else 'REQUIRED'), 'finalization outcome mismatch')
    return obj['outcome']


def load_lock(value):
    raw=b.read_text(b.argument_path(value));b.require(b.sha(raw)==ACCEPTED_LOCK,'not the accepted M6.1 input lock')
    return b.decode_json(raw)


def main(argv=None):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['prepare','validate-response'])
    parser.add_argument('--input-lock',required=True);parser.add_argument('--output',required=True)
    parser.add_argument('--request');parser.add_argument('--response');parser.add_argument('--evidence')
    parser.add_argument('--worker-environment-sha256', help='independently verified/reviewed actual collector environment hash, otherwise null')
    args=parser.parse_args(argv)
    try:
        b.require(sys.flags.isolated,'isolated Python required')
        lock=load_lock(args.input_lock);request=request_for(lock,args.worker_environment_sha256);out=b.argument_path(args.output)
        b.require(not out.exists() and out.parent.is_dir(),'fresh metadata output required')
        if args.action=='prepare':
            out.mkdir(mode=0o700)
            for name,obj in [('request.json',request),('operations.json',operations(request)),('response-template.json',template(request))]:b.write_json(out/name,obj)
            b.write_json(out/'receipt.json',{'status':'PASS','execution':'BLOCKED','worker_environment_sha256':args.worker_environment_sha256,
                'input_lock_sha256':ACCEPTED_LOCK,'files':{p.name:b.file_hash(p) for p in out.iterdir()}})
            print('PASS prepared fixed metadata; execution BLOCKED; no servicing executor exists');return 0
        b.require(args.request and args.response and args.evidence,'request, response and evidence paths required')
        actual=b.decode_json(b.read_text(b.argument_path(args.request)));validate_request(actual,lock,args.worker_environment_sha256)
        response=b.decode_json(b.read_text(b.argument_path(args.response)));result=validate_response(response,request,b.argument_path(args.evidence))
        out.mkdir(mode=0o700)
        b.write_json(out/'validation.json',{'validation':'PASS','claimed_outcome':result,'runtime_acceptance':'NOT RUN',
            'execution_authorized':False,'request_sha256':b.sha(b.canonical(request)),'response_sha256':b.sha(b.canonical(response)),
            'meaning':'structure/content-digest consistency only, not publisher trust, worker approval or runtime proof'})
        print('PASS response metadata validation; claimed outcome '+result+'; no execution or runtime acceptance');return 0
    except (ValueError,OSError,KeyError,TypeError) as e:
        print('RESULT FAIL: '+str(e),file=sys.stderr);return 1


if __name__=='__main__':sys.exit(main())
