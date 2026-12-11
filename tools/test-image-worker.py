#!/usr/bin/env -S python3 -I
"""Synthetic independent-worker VM and servicing-contract safety tests. No VM/disk creation."""
import argparse
import contextlib
import copy
import importlib.util
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.dont_write_bytecode=True
ROOT=Path(__file__).resolve().parent.parent

def load(name,file):
    spec=importlib.util.spec_from_file_location(name,ROOT/'tools'/file)
    m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
v=load('worker_vm','image-worker-vm.py');r=load('worker_request','image-worker-request.py')


class WorkerSafety(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup)
        self.repo=Path(self.tmp.name);(self.repo/'build/m6').mkdir(parents=True)
        self.root=self.repo/'build/m6/windows10-worker-test'
        self.args=argparse.Namespace(action='create',root=str(self.root),confirm_create_independent_disk=True)
        self.executables={n:Path('/trusted/'+n) for n in v.PINS}
        self.calls=[]
        self.patches=[patch.object(v,'REPO',self.repo),patch.object(v,'tools',return_value=self.executables),
                      patch.object(v,'maintenance'),patch.object(v,'capacity',return_value={}),
                      patch.object(v,'command',side_effect=self.command)]
        for p in self.patches:p.start();self.addCleanup(p.stop)

    def command(self,argv,dest):
        args=[str(a) for a in argv];self.calls.append(args)
        if args[1]=='create':
            p=Path(args[-2]);self.assertEqual(p.read_bytes(),b'');p.write_bytes(b'SYNTHETIC NOT QCOW2')
            raw=b'created'
        elif args[1]=='info':
            raw=json.dumps([{'filename':str(self.root/'worker.qcow2'),'format':'qcow2','virtual-size':v.SIZE}]).encode()
        else:raw=b'check ok'
        dest.write_bytes(raw);return raw

    def create(self):
        with contextlib.redirect_stdout(io.StringIO()):v.execute(self.args)

    def test_fresh_independent_disk_definition(self):
        self.create();v.owned(self.root)
        self.assertTrue(self.calls)
        self.assertEqual(self.calls[0][1],'create')
        self.assertNotIn('-b',self.calls[0]);self.assertNotIn('-F',self.calls[0])
        self.assertFalse(any('qemu-system' in arg for row in self.calls for arg in row))
        self.assertEqual(self.calls[0][-1],'80G')

    def test_no_confirmation_or_existing_root(self):
        self.args.confirm_create_independent_disk=False
        with self.assertRaises(ValueError):self.create()
        self.assertFalse(self.root.exists());self.args.confirm_create_independent_disk=True
        self.root.mkdir();(self.root/'keep').write_text('keep')
        with self.assertRaises(ValueError):self.create()
        self.assertEqual((self.root/'keep').read_text(),'keep');self.assertEqual(self.calls,[])

    def test_no_lab_path_or_alias(self):
        for value in [self.repo/'lab/local',self.repo/'build/m6/../windows10-worker-x',
                      '//'+str(self.root).lstrip('/'),self.repo/'build/m6/other',str(self.root)+',bad']:
            with self.subTest(value=value),self.assertRaises(ValueError):v.root_path(value)
        link=self.repo/'build/m6/windows10-worker-link';link.symlink_to(self.repo)
        with self.assertRaises(ValueError):v.root_path(link)

    def test_no_backing_or_snapshots(self):
        self.create()
        base={'filename':str(self.root/'worker.qcow2'),'format':'qcow2','virtual-size':v.SIZE}
        variants=[[base,base],[]]
        for key,value in [('backing-filename','win7.qcow2'),('format','raw'),('snapshots',[{}]),
                          ('encrypted',True),('virtual-size',123),('filename','wrong')]:
            variants.append([dict(base,**{key:value})])
        for rows in variants:
            with self.subTest(rows=rows),patch.object(v,'command',return_value=json.dumps(rows).encode()):
                with self.assertRaises(ValueError):v.disk_info(self.root/'worker.qcow2',self.repo/'unused',self.executables)

    def test_argv_offline_only_one_writable_disk(self):
        argv=v.qemu_argv(self.executables,self.root,self.root/'runs/a',
            [{'path':'/safe/windows10.iso'},{'path':'/safe/transfer.iso'}],True)
        self.assertEqual(argv[argv.index('-nic')+1],'none');self.assertNotIn('-b',argv)
        drives=[argv[i+1] for i,a in enumerate(argv) if a=='-drive']
        self.assertEqual(sum('readonly=on' not in x for x in drives),1)
        self.assertIn(str(self.root/'worker.qcow2'),drives[0]);self.assertTrue(all('readonly=on' in x for x in drives[1:]))
        self.assertNotIn('lab/local',' '.join(argv));self.assertNotIn('fsdev',' '.join(argv))

    def test_qmp_exit_is_not_shutdown_proof(self):
        self.assertFalse(v.guest_shutdown([]))
        self.assertFalse(v.guest_shutdown([{'event':'SHUTDOWN','data':{'guest':False,'reason':'host-qmp-quit'}}]))
        self.assertTrue(v.guest_shutdown([{'event':'SHUTDOWN','data':{'guest':True,'reason':'guest-shutdown'}}]))

    def test_low_space_and_live_qemu(self):
        self.patches[2].stop();self.patches[3].stop()
        with patch.object(v.shutil,'disk_usage',return_value=argparse.Namespace(free=1024)):
            with self.assertRaises(ValueError):v.capacity(self.root.parent)
        with patch.object(v.os,'geteuid',return_value=1000),patch.object(v.subprocess,'check_output',return_value='qemu-system-x86\n'):
            with self.assertRaises(ValueError):v.maintenance()

    def test_latest_launch_required_for_verification(self):
        self.create()
        v.b.write_json(self.root/'launch-order/000001.json',{'run_id':'setup-01'})
        v.require_latest(self.root,'setup-01')
        v.b.write_json(self.root/'launch-order/000002.json',{'run_id':'tools-01'})
        with self.assertRaises(ValueError):v.require_latest(self.root,'setup-01')
        v.require_latest(self.root,'tools-01')

    def test_media_pin_and_disk_rejection(self):
        p=self.repo/'media.iso';p.write_bytes(b'synthetic ISO')
        args=argparse.Namespace(install_iso=str(p),install_sha256=v.b.sha(p.read_bytes()),transfer_iso=None,transfer_sha256=None)
        self.assertEqual(len(v.media(args)),1)
        args.install_sha256='0'*64
        with self.assertRaises(ValueError):v.media(args)
        p=self.repo/'win7.qcow2';p.write_bytes(b'synthetic');args.install_iso=str(p);args.install_sha256=v.b.sha(p.read_bytes())
        with self.assertRaises(ValueError):v.media(args)


class RequestSafety(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.evidence=Path(self.tmp.name)
        p=r.policy();self.lock={'inputs':{id:meta for id,meta in p['assets'].items()}}
        self.request=r.request_for(self.lock);self.response=r.template(self.request)

    def test_fixed_plan_null_worker_and_no_execution(self):
        r.validate_request(self.request,self.lock)
        self.assertIsNone(self.request['worker_environment_sha256']);self.assertFalse(self.request['execution_authorized'])
        ops=r.operations(self.request)
        self.assertTrue(all(op['execute'] is False and op['status']=='NOT RUN' for op in ops))
        self.assertEqual([p['kb'] for p in self.request['packages']],r.policy()['profile']['baseline']['ordered_packages'])
        self.assertEqual(self.request['source']['source_index'],4);self.assertEqual(self.request['source']['output_index'],1)
        self.assertEqual(self.request['source']['compression'],'max')
        self.assertEqual(r.validate_response(self.response,self.request,self.evidence),'NOT RUN')

    def test_fixed_request_rejections(self):
        for key,value in [('execution_authorized',True),('hook','arbitrary'),('operation_set','other'),
                          ('worker_environment_sha256','0'*64)]:
            obj=copy.deepcopy(self.request);obj[key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):r.validate_request(obj,self.lock)
        for change in [lambda o:o['packages'].reverse(),lambda o:o['source'].update(compression='LZMS'),
                       lambda o:o['packages'][0].update(cab_sha256='0'*64)]:
            obj=copy.deepcopy(self.request);change(obj)
            with self.assertRaises(ValueError):r.validate_request(obj,self.lock)

    def candidate(self):
        self.request=r.request_for(self.lock,'1'*64);obj=r.template(self.request)
        p=self.evidence/'op.log';p.write_bytes(b'SYNTHETIC COMMAND OBSERVATION, NOT NATIVE EVIDENCE')
        obj['artifacts']=[dict(r.b.file_hash(p),id='log',path='op.log')]
        obj.update(worker_environment_sha256='1'*64,outcome='CANDIDATE',source_before_sha256=self.request['source']['sha256'],
                   source_after_sha256=self.request['source']['sha256'],output_wim_sha256='2'*64,mounted_images_remaining=0,finalization='NOT REQUIRED')
        for op in obj['operations']:op.update(status='PASS',exit_code=0,log_refs=['log'])
        for pkg in obj['packages']:pkg['state']='Installed'
        return obj

    def test_candidate_is_not_runtime_acceptance(self):
        obj=self.candidate();self.assertEqual(r.validate_response(obj,self.request,self.evidence),'CANDIDATE')
        obj['runtime_acceptance']='PASS'
        with self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)

    def test_candidate_failure_states_and_pins(self):
        base=self.candidate()
        for change in [lambda o:o.update(source_after_sha256='0'*64),lambda o:o.update(mounted_images_remaining=1),
                       lambda o:o.update(worker_environment_sha256='0'*64),lambda o:o['packages'][0].update(state='Superseded'),
                       lambda o:o['operations'][0].update(exit_code=3010),lambda o:o['operations'][1].update(id='unknown'),
                       lambda o:o['artifacts'][0].update(sha256='0'*64),lambda o:o['artifacts'][0].update(path='../escape'),
                       lambda o:o['operations'][0].update(log_refs=['missing'])]:
            obj=copy.deepcopy(base);change(obj)
            with self.subTest(change=change),self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)

    def test_pending_requires_finalization_not_installed(self):
        obj=self.candidate();obj['packages'][0]['state']='Install Pending'
        with self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)
        obj.update(outcome='FINALIZATION REQUIRED',finalization='REQUIRED')
        self.assertEqual(r.validate_response(obj,self.request,self.evidence),'FINALIZATION REQUIRED')

    def test_failure_prefix_preserves_3010_and_logs(self):
        obj=self.candidate()
        obj.update(outcome='BLOCKED',output_wim_sha256=None,mounted_images_remaining=1,finalization='REQUIRED')
        for row in obj['operations'][1:]:row.update(status='NOT RUN',exit_code=None,log_refs=[])
        obj['operations'][0].update(status='BLOCKED',exit_code=3010)
        self.assertEqual(r.validate_response(obj,self.request,self.evidence),'BLOCKED')
        obj['operations'][2].update(status='PASS',exit_code=0,log_refs=['log'])
        with self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)

    def test_artifact_alias_and_link(self):
        obj=self.candidate();extra=copy.deepcopy(obj['artifacts'][0]);extra.update(id='second',path='OP.LOG');obj['artifacts'].append(extra)
        with self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)
        obj=self.candidate();(self.evidence/'alias.log').symlink_to(self.evidence/'op.log');obj['artifacts'][0]['path']='alias.log'
        with self.assertRaises(ValueError):r.validate_response(obj,self.request,self.evidence)


class ReceiptSafety(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.root=Path(self.tmp.name)
        self.verifier=load('worker_verifier','verify-image-worker.py')
        self.transfer=load('worker_transfer','image-worker-transfer.py')
        self.collector_pin='c'*64

    def bundle(self,missing=False):
        b=v.b;root=self.root/'receipts';root.mkdir();(root/'commands').mkdir();(root/'scratch').mkdir()
        tool={'path':'C:\\Windows\\System32\\dism.exe','present':True,'fileVersion':'10.0.19041.1',
              'length':10,'sha256':'a'*64,'signature':{'status':'Valid'},'executionEligible':True,
              'dependencies':[],'inventoryStatus':'PASS'}
        env={'schemaVersion':1,'kind':'windows76.image-worker.environment',
             'operatingSystem':{'architecture':'AMD64','productType':1,'build':19045,'ubr':1,'version':'10.0.19045','installationType':'Client'},
             'powershell':{'edition':'Desktop','processArchitecture':'AMD64'},
             'storage':{'workspaceFileSystem':'NTFS','outputFileSystem':'NTFS'},'adk':{'registryStatus':'PASS'},
             'tools':{n:copy.deepcopy(tool) for n in ('nativeDism','adkDism','oscdimg')}}
        if missing:env['tools']['oscdimg'].update(present=False,sha256=None,executionEligible=False,inventoryStatus='BLOCKED')
        (root/'environment.json').write_bytes(b.canonical(env));(root/'source-script.sha256').write_text(self.collector_pin+'\n')
        commands=[]
        for id in self.verifier.COMMAND_IDS:
            name={'native':'nativeDism','adk':'adkDism','oscdimg':'oscdimg'}[id.split('-')[0]]
            args=['/?'] if name=='oscdimg' else (
                ['/English','/LogPath:commands\\'+id+'.dism.log','/ScratchDir:scratch','/?']
                if id.endswith('-help') else ['/English','/Get-MountedWimInfo',
                    '/LogPath:commands\\'+id+'.dism.log','/ScratchDir:scratch'])
            c={'id':id,'tool':name,'executable':env['tools'][name]['path'],'arguments':args,'workingDirectory':'.',
               'stdout':'commands/'+id+'.stdout.bin','stderr':'commands/'+id+'.stderr.bin','status':'PASS',
               'exitCode':0,'timedOut':False,'outputLimitExceeded':False,'captureIncomplete':False,'exitInterpretation':'ZERO_EXIT'}
            if missing and id=='oscdimg-help':c.update(status='BLOCKED',exitCode=None)
            else:
                (root/c['stdout']).write_bytes(b'SYNTHETIC OBSERVATION');(root/c['stderr']).write_bytes(b'')
            commands.append(c)
        receipt={'schemaVersion':1,'kind':'windows76.image-worker.receipt','status':'BLOCKED' if missing else 'PASS',
                 'blockers':['missing tool'] if missing else [],'fileInventoryComplete':True,'collector':{'sha256':self.collector_pin},
                 'environment':{'path':'environment.json','sha256':b.sha((root/'environment.json').read_bytes())},
                 'commands':commands,'runtime':{'workspaceFreeBytes':40*v.GIB,'outputFreeBytes':40*v.GIB},'files':[]}
        self.seal(root,receipt);return root,receipt

    def seal(self,root,receipt):
        receipt['files']=[{'path':p.relative_to(root).as_posix(),'length':p.stat().st_size,'sha256':v.b.file_hash(p)['sha256']}
                          for p in sorted(root.rglob('*')) if p.is_file() and p.name!='receipt.json']
        (root/'receipt.json').write_bytes(v.b.canonical(receipt))

    def test_bundle_exact_hashes_empty_scratch_and_blockers(self):
        root,receipt=self.bundle()
        result=self.verifier.verify(root,self.collector_pin)
        self.assertEqual(result['byte_verification'],'PASS');self.assertEqual(result['collector_observed_readiness'],'PASS')
        self.assertFalse(result['execution_authorized']);self.assertIn('PENDING',result['security_clearance'])
        (root/'commands/native-help.stdout.bin').write_bytes(b'tampered')
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)

    def test_missing_tool_coherent_blocked_bundle(self):
        root,receipt=self.bundle(missing=True)
        result=self.verifier.verify(root,self.collector_pin)
        self.assertEqual(result['byte_verification'],'PASS');self.assertEqual(result['collector_observed_readiness'],'BLOCKED')

    def test_unknown_collector_command_and_os(self):
        root,receipt=self.bundle();receipt['commands'][0]['arguments']=['/Add-Package']
        (root/'receipt.json').write_bytes(v.b.canonical(receipt))
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)
        receipt['commands'][0]['arguments']=['/English','/LogPath:commands\\native-help.dism.log','/ScratchDir:scratch','/?']
        env=json.loads((root/'environment.json').read_bytes());env['operatingSystem']['build']=26100
        (root/'environment.json').write_bytes(v.b.canonical(env));receipt['environment']['sha256']=v.b.sha((root/'environment.json').read_bytes());self.seal(root,receipt)
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)

    def test_unlisted_file_or_false_manifest_or_script_pin(self):
        root,receipt=self.bundle()
        with self.assertRaises(ValueError):self.verifier.verify(root,'0'*64)
        receipt['fileInventoryComplete']=False;(root/'receipt.json').write_bytes(v.b.canonical(receipt))
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)
        receipt['fileInventoryComplete']=True;(root/'receipt.json').write_bytes(v.b.canonical(receipt));(root/'extra').write_bytes(b'extra')
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)

    def test_dism_help_order_and_zero_exit_remain_strict(self):
        root,receipt=self.bundle()
        for index in (0,2):
            command=receipt['commands'][index];correct=list(command['arguments'])
            self.assertEqual(correct[-1],'/?')
            command['arguments']=[correct[0],correct[-1],*correct[1:-1]]
            self.seal(root,receipt)
            with self.assertRaisesRegex(ValueError,'non-allowlisted collector command'):
                self.verifier.verify(root,self.collector_pin)
            command['arguments']=correct
            command['exitCode']=87
            self.seal(root,receipt)
            with self.assertRaisesRegex(ValueError,'unexpected command PASS nonzero'):
                self.verifier.verify(root,self.collector_pin)
            command['status']='BLOCKED';receipt['status']='BLOCKED'
            self.seal(root,receipt)
            self.assertEqual(self.verifier.verify(root,self.collector_pin)['collector_observed_readiness'],'BLOCKED')
            command.update(status='PASS',exitCode=0);receipt['status']='PASS'
        self.seal(root,receipt)
        self.assertEqual(self.verifier.verify(root,self.collector_pin)['collector_observed_readiness'],'PASS')

    def test_nonzero_help_needs_recognizable_output(self):
        root,receipt=self.bundle();cmd=receipt['commands'][-1];cmd.update(exitCode=2,exitInterpretation='NONZERO_HELP_OBSERVED')
        self.seal(root,receipt)
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)
        (root/cmd['stdout']).write_bytes(b'OSCDIMG\nUsage: oscdimg [options]\n');self.seal(root,receipt)
        self.assertTrue(self.verifier.verify(root,self.collector_pin)['warnings'])
        cmd['exitCode']=-1;self.seal(root,receipt)
        with self.assertRaises(ValueError):self.verifier.verify(root,self.collector_pin)

    def test_bounded_zip_export(self):
        import zipfile
        archive=self.root/'worker.zip'
        with zipfile.ZipFile(archive,'w') as z:
            for name in ['receipt.json','environment.json','source-script.sha256']:z.writestr(name,'synthetic')
        out=self.root/'export';self.transfer.unpack(archive,out);self.assertEqual(len(list(out.iterdir())),3)
        with self.assertRaises(ValueError):self.transfer.unpack(archive,out)
        bad=self.root/'bad.zip'
        with zipfile.ZipFile(bad,'w') as z:z.writestr('../escape','bad')
        with self.assertRaises(ValueError):self.transfer.unpack(bad,self.root/'bad-export')
        self.assertFalse((self.root/'escape').exists())

    def test_windows_zip_separators_keep_traversal_and_alias_guards(self):
        import zipfile
        required=['receipt.json','environment.json','source-script.sha256']
        archive=self.root/'windows.zip'
        with zipfile.ZipFile(archive,'w') as z:
            for name in required:z.writestr(name,'synthetic')
            z.writestr('scratch\\','')
            z.writestr('commands\\raw.bin','observed')
        out=self.root/'windows-export';self.transfer.unpack(archive,out)
        self.assertEqual((out/'commands/raw.bin').read_text(),'observed')
        self.assertFalse((out/'commands\\raw.bin').exists())
        for i,bad in enumerate(['..\\escape','C:\\escape','\\\\server\\share']):
            path=self.root/f'bad-windows-{i}.zip'
            with zipfile.ZipFile(path,'w') as z:
                for name in required:z.writestr(name,'synthetic')
                z.writestr(bad,'bad')
            with self.assertRaises(ValueError):self.transfer.unpack(path,self.root/f'bad-out-{i}')
        path=self.root/'alias-windows.zip'
        with zipfile.ZipFile(path,'w') as z:
            for name in required:z.writestr(name,'synthetic')
            z.writestr('commands\\raw.bin','one');z.writestr('commands/raw.bin','two')
        with self.assertRaises(ValueError):self.transfer.unpack(path,self.root/'alias-out')

    def test_qmp_short_endpoint_and_optional_receipt_disk(self):
        argv=v.qemu_argv({n:Path('/trusted/'+n) for n in v.PINS},self.root,self.root/'long-run',[],False,Path('/tmp/private/qmp.sock'))
        self.assertIn('unix:/tmp/private/qmp.sock,server=on,wait=off',argv)
        with self.assertRaises(OSError):v.qemu_argv({n:Path('/trusted/'+n) for n in v.PINS},self.root,self.root/'run',[],False,receipt_disk=True)


if __name__=='__main__':unittest.main(verbosity=2)
