#!/usr/bin/env -S python3 -I
"""Verify exported worker collector bytes on Linux, never execute receipt-controlled commands."""
import argparse
import importlib.util
from pathlib import Path
import re
import sys

sys.dont_write_bytecode=True
REPO=Path(__file__).resolve().parent.parent
spec=importlib.util.spec_from_file_location('readonly_builder',REPO/'tools/image-builder.py')
b=importlib.util.module_from_spec(spec);spec.loader.exec_module(b)
MAX_BYTES=32*1024**2
COMMAND_IDS=['native-help','native-mounted','adk-help','adk-mounted','oscdimg-help']


def hexpin(s):return isinstance(s,str) and re.fullmatch('[0-9a-f]{64}',s) is not None


def verify(root,collector_pin):
    b.safe_path(root);b.require(root.is_dir(),'receipt directory required')
    b.require(hexpin(collector_pin),'independently supplied collector SHA256 required')
    receipt=b.decode_json(b.read_text(root/'receipt.json'))
    b.require(isinstance(receipt,dict) and receipt.get('schemaVersion')==1 and
              receipt.get('kind')=='windows76.image-worker.receipt','unknown collector receipt schema')
    b.require(receipt.get('fileInventoryComplete') is True,'incomplete collector manifest')
    b.require(receipt.get('status') in ('PASS','BLOCKED') and isinstance(receipt.get('blockers'),list),'invalid receipt status')
    b.require(receipt.get('collector')=={'sha256':collector_pin},'collector identity mismatch')
    files=receipt.get('files');b.require(isinstance(files,list) and len(files)<=1024,'file manifest required/bounded')
    pins={};total=0;names=set()
    for item in files:
        b.require(isinstance(item,dict) and set(item)=={'path','length','sha256'},'manifest entry keys')
        name=item['path'];b.relative(name)
        b.require(name!='receipt.json' and name.casefold() not in names and
                  type(item['length']) is int and item['length']>=0 and hexpin(item['sha256']),'invalid manifest name/hash/size')
        total+=item['length'];b.require(total<=MAX_BYTES,'receipt size bound')
        names.add(name.casefold());pins[name]={'bytes':item['length'],'sha256':item['sha256']}
    b.require({'environment.json','source-script.sha256'}<=set(pins),'missing environment or source identity')
    # Include receipt itself to verify exact tree, but never trust a self-hash inside it.
    inventory=dict(pins);inventory['receipt.json']=b.file_hash(root/'receipt.json')
    actual,entries=b.tree(root)
    b.require(set(actual)==set(inventory), 'unlisted or missing collector file')
    expected_entries=set(inventory)|{'commands','scratch'}
    for name in inventory:expected_entries.update(str(p) for p in Path(name).parents if str(p)!='.')
    b.require(all(e in expected_entries or e.startswith('scratch/') and e not in actual for e in entries), 'unexpected collector directory')
    for name,pin in inventory.items():b.file_hash(actual[name],pin)
    source=b.read_text(root/'source-script.sha256').decode('ascii')
    b.require(source==collector_pin+'\n','source script identity disagrees')
    env_pin=pins['environment.json']['sha256']
    b.require(receipt.get('environment')=={'path':'environment.json','sha256':env_pin},'environment identity mismatch')
    env=b.decode_json(b.read_text(root/'environment.json'))
    b.require(isinstance(env,dict) and set(env)=={'schemaVersion','kind','operatingSystem','powershell','storage','adk','tools'} and
              env['schemaVersion']==1 and env['kind']=='windows76.image-worker.environment','environment schema')
    os=env['operatingSystem'];b.require(isinstance(os,dict),'OS object required')
    b.require(os.get('architecture')=='AMD64' and os.get('productType')==1 and type(os.get('build')) is int and
              19041<=os['build']<=19045 and type(os.get('ubr')) is int and os['ubr']>=0 and
              isinstance(os.get('version'),str) and os['version'].startswith('10.0.') and
              os.get('installationType')=='Client','Windows10 AMD64 client 19041-19045 required, no Win11/server fallback')
    b.require(env['powershell'].get('edition')=='Desktop' and env['powershell'].get('processArchitecture')=='AMD64', 'native Desktop PowerShell required')
    b.require(env['storage']=={'workspaceFileSystem':'NTFS','outputFileSystem':'NTFS'},'NTFS workspace/output required')
    b.require(isinstance(env['tools'],dict) and set(env['tools'])=={'nativeDism','adkDism','oscdimg'},'tool set mismatch')
    warnings=[];blockers=list(receipt['blockers'])
    for name,tool in env['tools'].items():
        b.require(isinstance(tool,dict) and isinstance(tool.get('present'),bool),'invalid tool identity')
        if not tool['present']:
            b.require(tool.get('sha256') is None,'missing tool must not invent hash')
            blockers.append('missing '+name);continue
        b.require(hexpin(tool.get('sha256')) and type(tool.get('length')) is int and tool['length']>0 and
                  isinstance(tool.get('path'),str) and isinstance(tool.get('fileVersion'),str),'present tool requires actual identity')
        if name=='nativeDism' and not re.match(r'^10\.0\.1904[1-5]\.',tool['fileVersion']):blockers.append('native DISM is outside selected Windows10 19041-19045 family')
        if name=='adkDism' and not re.match(r'^10\.0\.19041\.',tool['fileVersion']):blockers.append('ADK DISM is not selected Windows10 2004/19041 family')
        if tool.get('executionEligible') is not True or tool.get('inventoryStatus')!='PASS':blockers.append('tool inventory/eligibility '+name)
        signature=tool.get('signature')
        if not isinstance(signature,dict) or signature.get('status')!='Valid':blockers.append('signature observation not Valid '+name)
        dependencies=tool.get('dependencies');b.require(isinstance(dependencies,list) and len(dependencies)<=512,'bounded dependency inventory required')
        seen=set()
        for d in dependencies:
            b.require(isinstance(d,dict) and isinstance(d.get('path'),str) and d['path'].casefold() not in seen and
                      d.get('present') is True and hexpin(d.get('sha256')) and type(d.get('length')) is int and d['length']>0,'dependency identity/alias')
            seen.add(d['path'].casefold())
    commands=receipt.get('commands');b.require(isinstance(commands,list) and len(commands)<=5 and
        [c.get('id') for c in commands]==COMMAND_IDS[:len(commands)],'fixed command inventory/order required')
    if len(commands)!=5:blockers.append('fixed command capture incomplete')
    for c in commands:
        tool_name={'native':'nativeDism','adk':'adkDism','oscdimg':'oscdimg'}[c['id'].split('-')[0]]
        expected_args=['/?'] if tool_name=='oscdimg' else (
            ['/English','/LogPath:commands\\'+c['id']+'.dism.log','/ScratchDir:scratch','/?']
            if c['id'].endswith('-help') else ['/English','/Get-MountedWimInfo',
                '/LogPath:commands\\'+c['id']+'.dism.log','/ScratchDir:scratch'])
        b.require(c.get('tool')==tool_name and c.get('executable')==env['tools'][tool_name]['path'] and
                  c.get('arguments')==expected_args and c.get('workingDirectory')=='.','non-allowlisted collector command')
        for stream in ('stdout','stderr'):
            b.require(c.get(stream)=='commands/'+c['id']+'.'+stream+'.bin','unexpected fixed command stream path')
            b.require(c[stream] in pins or c.get('status')=='BLOCKED','successful command missing hashed raw stream')
        b.require(c.get('status') in ('PASS','BLOCKED') and (c.get('exitCode') is None or type(c['exitCode']) is int),'command status/exit')
        if c['status']!='PASS' or any(c.get(k) is not False for k in ('timedOut','outputLimitExceeded','captureIncomplete')):
            blockers.append('command incomplete '+c['id'])
        elif c['exitCode']!=0:
            b.require(c['id']=='oscdimg-help' and type(c['exitCode']) is int and 1<=c['exitCode']<=255 and c.get('exitInterpretation')=='NONZERO_HELP_OBSERVED', 'unexpected command PASS nonzero')
            help_text=(b.read_text(root/c['stdout'],4*1024**2)+b.read_text(root/c['stderr'],4*1024**2)).decode('ascii',errors='replace')
            b.require(re.search(r'\bOSCDIMG\b',help_text,re.I) and re.search(r'^\s*(usage\s*:|oscdimg\s+\[)',help_text,re.I|re.M), 'unrecognized oscdimg nonzero help')
            warnings.append('oscdimg nonzero help usage observed; not build capability proof')
    runtime=receipt.get('runtime',{})
    b.require(type(runtime.get('workspaceFreeBytes')) is int and type(runtime.get('outputFreeBytes')) is int,'runtime storage observations required')
    if runtime['workspaceFreeBytes']<32*1024**3:blockers.append('scratch space below32GiB')
    if env['adk'].get('registryStatus')!='PASS':blockers.append('ADK registry inventory incomplete')
    if receipt['status']=='PASS':b.require(not blockers,'collector PASS contradicts readiness observations')
    else:blockers.append('collector reports BLOCKED')
    return {'schema':'w76-worker-receipt-verification/1','byte_verification':'PASS',
        'collector_observed_readiness':'BLOCKED' if blockers else 'PASS','environment_sha256':env_pin,
        'receipt_sha256':inventory['receipt.json']['sha256'],'collector_sha256':collector_pin,
        'files_verified':len(pins),'blockers':blockers,'warnings':warnings,
        'publisher_authentication':'NOT independently verified on Linux; signatures are guest observations',
        'security_clearance':'PENDING maintainer review of Windows ESU/ADK advisories and actual versions',
        'mounted_image_inventory':'review raw native-mounted/adk-mounted output; no automatic localization-dependent empty-list assertion',
        'execution_authorized':False,'servicing_execution':'BLOCKED pending independent identity/security/mount review and separate authorization'}


def main(argv=None):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--receipts',required=True);parser.add_argument('--collector-sha256',required=True);parser.add_argument('--output',required=True)
    args=parser.parse_args(argv)
    try:
        b.require(sys.flags.isolated,'isolated Python required')
        root=b.argument_path(args.receipts);out=b.argument_path(args.output)
        b.require(not out.exists() and out.parent.is_dir() and root!=out and root not in out.parents,'fresh disjoint metadata output required')
        result=verify(root,args.collector_sha256);out.mkdir(mode=0o700);b.write_json(out/'verification.json',result)
        print('PASS exported bytes verified; servicing BLOCKED pending review/authorization');return 0
    except (ValueError,OSError,KeyError,TypeError,UnicodeError) as e:
        print('RESULT FAIL: '+str(e),file=sys.stderr);return 1


if __name__=='__main__':sys.exit(main())
