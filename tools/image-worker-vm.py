#!/usr/bin/env -S python3 -I
"""Dedicated Desktop Windows10 worker: metadata plan, maintainer-only create/launch/verify."""
import argparse
import fcntl
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import socket
import stat
import tempfile
import subprocess
import sys
import threading
import time

sys.dont_write_bytecode = True
REPO = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location('readonly_builder', REPO/'tools/image-builder.py')
b = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b)
GIB = 1024**3
SIZE = 80*GIB
RESERVE = 20*GIB
PINS = {'qemu-system-x86_64':'0adbbf30060e18bf6674de5e0c4c200cf002669447702cc0cb492bdce270b176',
        'qemu-img':'977a192f64a6b0bbb2c24f8b85a30024efd43a125dc936361425507ea2fdd69b',
        'bios':'ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650'}
PROFILE = 'win10-worker-i440fx-11.1-kvm-4cpu-8192MiB-80GiB-ide-offline-v1'


def path(value):
    p = b.argument_path(value)
    b.require(not any(c in str(p) for c in ',\r\n:'), 'unsupported QEMU path characters')
    return p


def root_path(value):
    p = path(value)
    b.require(p.parent == REPO/'build/m6' and re.fullmatch(r'windows10-worker-[a-z0-9-]+',p.name),
              'worker root must be build/m6/windows10-worker-NAME in this checkout')
    return p


def tools():
    policy = b.decode_json(b.read_text(REPO/'tools/image-builder-policy.json'))
    b.require(b.file_hash(REPO/'flake.lock')['sha256']==policy['repo_pins']['flake.lock'], 'flake drift')
    found = {}
    for name in ('qemu-system-x86_64','qemu-img'):
        value = shutil.which(name)
        b.require(value, 'missing pinned '+name)
        p = Path(value).resolve()
        b.require(str(p).startswith('/nix/store/') and b.file_hash(p)['sha256']==PINS[name], 'tool pin drift')
        found[name] = p
    found['bios'] = found['qemu-system-x86_64'].parent.parent/'share/qemu/bios-256k.bin'
    b.require(b.file_hash(found['bios'])['sha256']==PINS['bios'],'firmware pin drift')
    return found


def maintenance():
    b.require(os.geteuid()!=0, 'run as maintainer, not root')
    ps = subprocess.check_output(['ps','-eo','comm='],text=True)
    b.require(not any(s.strip().startswith(('qemu-system','qemu-kvm')) for s in ps.splitlines()),
              'visible QEMU present; establish exclusive maintenance window')


def capacity(parent, allocated=0):
    free = shutil.disk_usage(parent).free
    required = max(0,SIZE-allocated)+RESERVE+2*GIB
    b.require(free>=required, 'insufficient host space for remaining disk growth +20GiB reserve +2GiB overhead')
    return {'free_bytes':free,'required_free_bytes':required,'disk_virtual_bytes':SIZE,'host_reserve_bytes':RESERVE}


def command(argv, dest):
    data, errors = b.capture(argv, 1024*1024)
    with dest.open('xb') as f: f.write(data+errors)
    return data


def disk_info(disk, dest, executables):
    rows = json.loads(command([executables['qemu-img'],'info','--output=json','--backing-chain',disk],dest))
    b.require(isinstance(rows,list) and len(rows)==1,'independent disk only, no backing chain')
    row = rows[0]
    b.require(row.get('format')=='qcow2' and row.get('virtual-size')==SIZE and
              Path(row['filename']).absolute()==disk and not row.get('snapshots') and not row.get('encrypted') and
              not any(row.get(k) for k in ('backing-filename','full-backing-filename','backing-filename-format')),
              'unexpected worker disk identity/format/backing/snapshot')
    return row


def owned(root):
    obj = b.decode_json(b.read_text(root/'owner.json'))
    b.require(obj=={'schema':'w76-dedicated-worker/1','profile':PROFILE,'root':str(root),'disk':'worker.qcow2',
                    'virtual_bytes':SIZE,'independent':True}, 'unrecognized worker ownership')
    b.regular(root/'worker.qcow2')


def launch_order(root):
    directory=path(root/'launch-order')
    entries=sorted(directory.iterdir())
    b.require(len(entries)<=1024 and [p.name for p in entries]==[f'{i:06d}.json' for i in range(1,len(entries)+1)],
              'unrecognized launch-order history')
    return entries


def require_latest(root,run_id):
    entries=launch_order(root)
    b.require(entries and b.decode_json(b.read_text(entries[-1]))=={'run_id':run_id},
              'only latest launched run can be verified/exported; preserve earlier evidence')


def media(args):
    result = []
    for prefix in ('install','transfer'):
        value, digest = getattr(args,prefix+'_iso',None),getattr(args,prefix+'_sha256',None)
        b.require(bool(value)==bool(digest), 'media path and independently supplied hash required together')
        if value:
            p=path(value)
            b.require(p.suffix.casefold()=='.iso', 'only explicit ISO media, never lab disks')
            b.require(re.fullmatch('[0-9a-f]{64}',digest) and b.file_hash(p)['sha256']==digest, 'media pin mismatch')
            result.append({'id':prefix,'path':str(p),'sha256':digest})
    return result


def qemu_argv(executables, root, run, media_inputs, install=False, qmp_endpoint=None, receipt_disk=False):
    argv=[str(executables['qemu-system-x86_64']),'-no-user-config','-nodefaults','-machine','pc-i440fx-11.1',
          '-accel','kvm','-cpu','host','-smp','4','-m','8192','-bios',str(executables['bios']),
          '-nic','none','-vga','std','-display','gtk','-monitor','none',
          '-qmp','unix:'+str(qmp_endpoint or run/'qmp.sock')+',server=on,wait=off','-serial','file:'+str(run/'serial.log'),
          '-drive','file='+str(root/'worker.qcow2')+',format=qcow2,if=ide,index=0']
    if receipt_disk:
        b.require(b.regular(root/'receipts-fat16.img').st_size==64*1024**2, 'only fixed owned 64MiB receipt disk')
        b.require(b.decode_json(b.read_text(root/'receipt-disk-owner.json'))=={'schema':'w76-worker-receipt-disk/1',
            'file':'receipts-fat16.img','bytes':64*1024**2,'label':'W76RECEIPT','partition_offset_bytes':1048576}, 'receipt disk ownership mismatch')
        argv+=['-drive','file='+str(root/'receipts-fat16.img')+',format=raw,if=ide,index=1']
    for i,m in enumerate(media_inputs,2):
        argv+=['-drive','file='+m['path']+',format=raw,if=ide,index='+str(i)+',media=cdrom,readonly=on']
    return argv+['-boot','order='+('dc' if install else 'c')]


def qmp_capture(endpoint, done, result):
    """Observe only: negotiate QMP and retain events, never issue power/reset commands."""
    raw=bytearray();events=[]
    try:
        deadline=time.monotonic()+30
        with socket.socket(socket.AF_UNIX,socket.SOCK_STREAM) as sock:
            while True:
                try: sock.connect(str(endpoint));break
                except (FileNotFoundError,ConnectionRefusedError):
                    if done.wait(.1) or time.monotonic()>deadline: raise ValueError('QMP unavailable')
            sock.settimeout(1);pending=b''
            while True:
                try:chunk=sock.recv(65536)
                except socket.timeout:
                    if done.is_set():break
                    continue
                if not chunk:break
                raw.extend(chunk); b.require(len(raw)<=1024*1024,'QMP log limit')
                pending+=chunk
                while b'\n' in pending:
                    line,pending=pending.split(b'\n',1)
                    if not line.strip():continue
                    msg=json.loads(line)
                    if 'QMP' in msg:sock.sendall(b'{"execute":"qmp_capabilities"}\n')
                    if 'event' in msg:events.append(msg)
        result.update(events=events)
    except Exception as e:result['error']=str(e)
    result['raw']=bytes(raw)


def guest_shutdown(events):
    return any(e.get('event')=='SHUTDOWN' and e.get('data',{}).get('guest') is True and
               e['data'].get('reason')=='guest-shutdown' for e in events)


def execute(args):
    root=root_path(args.root);executables=tools()
    if args.action=='plan':
        output=path(args.output)
        b.require(not output.exists() and output.parent.is_dir(),'fresh metadata output with existing parent required')
        output.mkdir(mode=0o700)
        b.write_json(output/'worker-plan.json',{'schema':'w76-worker-vm-plan/1','profile':PROFILE,
            'root':str(root),'capacity':capacity(root.parent),'tools':{n:dict(b.file_hash(p),path=str(p)) for n,p in executables.items()},
            'cpu':4,'memory_mib':8192,'network':'none','disk_creation':'NOT RUN','vm_execution':'NOT RUN',
            'requires':['lawful media confirmation','maintainer create and launch flags','normal shutdown event and attestation']})
        print('PASS metadata plan; no disk created or VM launched');return
    maintenance()
    with (root.parent/'.windows10-worker.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        if args.action=='create':
            b.require(args.confirm_create_independent_disk,'explicit independent-disk creation confirmation required')
            b.require(not root.exists(),'worker root exists; preserve it')
            capacity(root.parent);root.mkdir(mode=0o700)
            # Exclusive reservation before qemu-img writes only this fresh owned file.
            with (root/'worker.qcow2').open('xb'):pass
            command([executables['qemu-img'],'create','-f','qcow2','-o','compat=1.1,preallocation=off',root/'worker.qcow2','80G'],root/'create.log')
            disk_info(root/'worker.qcow2',root/'created-info.json',executables)
            b.write_json(root/'owner.json',{'schema':'w76-dedicated-worker/1','profile':PROFILE,'root':str(root),
                                         'disk':'worker.qcow2','virtual_bytes':SIZE,'independent':True})
            (root/'runs').mkdir();(root/'launch-order').mkdir();print('PASS new independent worker disk created; VM NOT RUN');return
        owned(root)
        b.require(re.fullmatch('[a-z0-9][a-z0-9-]{0,39}',args.run_id or ''),'safe unique run ID required')
        run=root/'runs'/args.run_id;path(run)
        if args.action=='launch':
            b.require(args.confirm_boot and args.confirm_lawful_media,'explicit boot and lawful-input confirmations required')
            b.require(os.access('/dev/kvm',os.R_OK|os.W_OK),'KVM unavailable')
            available=next(int(s.split()[1])*1024 for s in Path('/proc/meminfo').read_text().splitlines() if s.startswith('MemAvailable:'))
            b.require(available>=10*GIB and os.cpu_count()>=4,'need 4 CPUs and 10GiB available host RAM')
            capacity(root.parent,(root/'worker.qcow2').stat().st_blocks*512)
            media_inputs=media(args)
            b.require(not args.install or any(m['id']=='install' for m in media_inputs),'installer ISO required for install boot')
            run.mkdir(mode=0o700)
            disk_info(root/'worker.qcow2',run/'before-info.json',executables)
            qmp_directory=Path(tempfile.mkdtemp(prefix='w76-worker-qmp-'))
            endpoint=qmp_directory/'qmp.sock'  # short private Unix path, independent of deep checkout/run paths
            b.require(len(os.fsencode(endpoint))<104, 'QMP endpoint too long')
            argv=qemu_argv(executables,root,run,media_inputs,args.install,endpoint,args.receipt_disk)
            b.write_json(run/'launch.json',{'schema':'w76-worker-launch/1','argv':argv,'profile':PROFILE,'media':media_inputs,
                'tools':{n:dict(b.file_hash(p),path=str(p)) for n,p in executables.items()},'lawful_inputs_attested':True})
            entries=launch_order(root)
            b.write_json(root/'launch-order'/f'{len(entries)+1:06d}.json',{'run_id':args.run_id})
            done=threading.Event();observed={}
            with (run/'qemu.log').open('xb') as log:
                proc=subprocess.Popen(argv,cwd=REPO,stdout=log,stderr=subprocess.STDOUT)
                observer=threading.Thread(target=qmp_capture,args=(endpoint,done,observed),daemon=True);observer.start()
                try:rc=proc.wait()
                except BaseException:
                    # Do not force-kill a guest or claim clean shutdown on interruption.
                    b.write_json(run/'interrupted.json',{'status':'BLOCKED','pid':proc.pid,'reason':'launcher interrupted; inspect live process and guest before recovery'})
                    raise
                finally:done.set()
                observer.join(5)
            b.require(not observer.is_alive(),'QMP observer did not finish; preserve run')
            if endpoint.exists() and stat.S_ISSOCK(endpoint.lstat().st_mode):
                endpoint.unlink()  # only our private, now disconnected QMP socket; never disk/run evidence
            if not any(qmp_directory.iterdir()):qmp_directory.rmdir()
            (run/'qmp.log').write_bytes(observed.pop('raw',b''))
            b.write_json(run/'exit.json',{'exit_code':rc,'qmp':observed,'guest_shutdown_observed':guest_shutdown(observed.get('events',[]))})
            b.require(rc==0,'QEMU failed; preserve disk and run')
            print('QEMU exited; verify normal guest shutdown separately, never infer it from exit0');return
        require_latest(root,args.run_id)
        b.require(args.confirm_normal_shutdown and args.shutdown_receipt,'normal shutdown attestation required')
        receipt=b.read_text(path(args.shutdown_receipt),65536)
        b.require(receipt.strip(),'empty shutdown attestation')
        result=b.decode_json(b.read_text(run/'exit.json'))
        b.require(result['exit_code']==0 and result['guest_shutdown_observed'] and not result['qmp'].get('error'),
                  'normal guest-shutdown QMP evidence missing; preserve, do not repair')
        launch=b.decode_json(b.read_text(run/'launch.json'))
        verify=run/'verification';verify.mkdir(mode=0o700)
        disk_info(root/'worker.qcow2',verify/'after-info.json',executables)
        command([executables['qemu-img'],'check',root/'worker.qcow2'],verify/'qcow2-check.log')
        for m in launch['media']:b.require(b.file_hash(path(m['path']))['sha256']==m['sha256'],'source media changed')
        b.write_json(verify/'receipt.json',{'schema':'w76-worker-host-verification/1','status':'PASS',
            'normal_shutdown_attested':True,'attestation_sha256':b.sha(receipt),'qmp_guest_shutdown':True,
            'full_worker_disk_hash':'NOT RUN; structural check only','independent_disk':True,
            'files':{p.name:b.file_hash(p) for p in verify.iterdir()},'guest_install_tool_readiness':'NOT ESTABLISHED by host checks'})
        print('PASS independent disk/structural/media/shutdown checks; guest tool identity still requires collector')


def main(argv=None):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['plan','create','launch','verify'])
    parser.add_argument('--root',default=str(REPO/'build/m6/windows10-worker-01'))
    parser.add_argument('--output');parser.add_argument('--run-id')
    for name in ('install','transfer'):
        parser.add_argument('--'+name+'-iso');parser.add_argument('--'+name+'-sha256')
    for name in ('confirm-create-independent-disk','confirm-boot','confirm-lawful-media','install','confirm-normal-shutdown'):
        parser.add_argument('--'+name,action='store_true')
    parser.add_argument('--shutdown-receipt');parser.add_argument('--receipt-disk',action='store_true',help='attach only the dedicated owned FAT16 receipt disk as second writable disk')
    args=parser.parse_args(argv)
    try:
        b.require(sys.flags.isolated,'isolated Python required')
        b.require(args.action!='plan' or args.output,'plan requires fresh metadata --output')
        execute(args);return 0
    except (ValueError,OSError,subprocess.SubprocessError,KeyError) as e:
        print('RESULT FAIL: '+str(e),file=sys.stderr);return 1


if __name__=='__main__':sys.exit(main())
