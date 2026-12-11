#!/usr/bin/env -S python3 -I
"""Owned receipt-disk export and bounded collector/servicing ZIP extraction; no host mount."""
import argparse
import fcntl
import importlib.util
from pathlib import Path
import shutil
import subprocess
import struct
import sys
import zipfile

sys.dont_write_bytecode=True
REPO=Path(__file__).resolve().parent.parent
spec=importlib.util.spec_from_file_location('worker_vm',REPO/'tools/image-worker-vm.py')
v=importlib.util.module_from_spec(spec);spec.loader.exec_module(v)
b=v.b
PINS={'mkfs.vfat':'42032bc067bba2bf2e54b4239a0d06e1f4ee6e9588a93760b5bd058eaf4c4ca6',
      'mcopy':'b7ae1d173810a74d5393a3d9c5766fe54a071e0b9db2c4bb33b06f42c799e9cc'}
SIZE=64*1024**2
OWNER={'schema':'w76-worker-receipt-disk/1','file':'receipts-fat16.img','bytes':SIZE,'label':'W76RECEIPT','partition_offset_bytes':1048576}


def executable(name):
    found=shutil.which(name);b.require(found,'missing pinned '+name)
    resolved=Path(found).resolve()
    b.require(str(resolved).startswith('/nix/store/') and b.file_hash(resolved)['sha256']==PINS[name], 'receipt tool identity mismatch')
    # mcopy dispatches by argv[0]; execute the named trusted store symlink, not mtools basename.
    named=Path(found)
    if name=='mcopy':named=resolved.parent/'mcopy'
    else:named=resolved
    return named


def unpack(archive,output,servicing=False):
    # Servicing logs are larger; collector export keeps its original strict bounds.
    total_limit=(512 if servicing else 32)*1024**2
    file_limit=(128 if servicing else 8)*1024**2
    entry_limit=2048 if servicing else 512
    b.safe_path(output)
    b.regular(archive);b.require(archive.stat().st_size<=total_limit,'ZIP size limit')
    b.require(not output.exists(),'fresh extraction directory required')
    with zipfile.ZipFile(archive) as z:
        entries=z.infolist();b.require(0<len(entries)<=entry_limit,'ZIP entry limit')
        total=0;seen=set();files=[]
        for entry in entries:
            # .NET Framework ZIP exports use backslash separators on Windows.
            # Normalize separators only; still reject traversal, aliases and special names.
            normalized=entry.filename.replace('\\','/')
            directory=normalized.endswith('/')
            name=normalized.rstrip('/') if directory else normalized
            b.relative(name);key=name.casefold()
            b.require(key not in seen and not entry.flag_bits&1 and (entry.external_attr>>16)&0o170000 not in (0o120000,0o060000,0o020000),'ZIP alias/link/encryption')
            seen.add(key);total+=entry.file_size
            b.require(total<=total_limit and entry.file_size<=file_limit,'ZIP expanded bound')
            if not directory:files.append((entry,name))
        required={'response.json'} if servicing else {'receipt.json','environment.json','source-script.sha256'}
        b.require(required<={name for _,name in files},'ZIP must contain receipt files directly, not enclosing folder')
        output.mkdir(mode=0o700)
        for entry,name in files:
            p=output/name;p.parent.mkdir(parents=True,exist_ok=True)
            with z.open(entry) as src,p.open('xb') as dst:
                remaining=entry.file_size
                while remaining:
                    data=src.read(min(65536,remaining));b.require(data,'truncated ZIP');dst.write(data);remaining-=len(data)
                b.require(not src.read(1),'ZIP exceeds declared length')


def main(argv=None):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['create','export','unpack-servicing'])
    parser.add_argument('--archive')
    parser.add_argument('--root',default=str(REPO/'build/m6/windows10-worker-01'))
    parser.add_argument('--confirm-create-receipt-disk',action='store_true')
    parser.add_argument('--verified-run');parser.add_argument('--output')
    args=parser.parse_args(argv)
    try:
        b.require(sys.flags.isolated,'isolated Python required')
        if args.action=='unpack-servicing':
            b.require(args.archive and args.output,'archive and fresh output required')
            archive=b.argument_path(args.archive);output=b.argument_path(args.output)
            identity=b.file_hash(archive)
            unpack(archive,output,servicing=True)
            b.require(b.file_hash(archive)==identity,'archive changed during extraction')
            print('PASS bounded servicing receipt extraction; run independent response validation next');return 0
        root=v.root_path(args.root);v.maintenance();v.owned(root)
        with (root.parent/'.windows10-worker.lock').open('a') as lock:
            fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
            disk=root/'receipts-fat16.img'
            if args.action=='create':
                b.require(args.confirm_create_receipt_disk,'explicit owned receipt-disk creation confirmation required')
                b.require(not disk.exists() and not (root/'receipt-disk-owner.json').exists(),'preserve existing receipt disk')
                tool=executable('mkfs.vfat')
                b.require(shutil.disk_usage(root).free>=SIZE+v.RESERVE,'receipt disk space/reserve insufficient')
                with disk.open('xb') as f:
                    f.truncate(SIZE)
                    mbr=bytearray(512)
                    mbr[446:462]=struct.pack('<B3sB3sII',0,b'\xfe\xff\xff',0x0e,b'\xfe\xff\xff',2048,SIZE//512-2048)
                    mbr[510:512]=b'\x55\xaa';f.write(mbr)
                # Formats only the just-reserved 64MiB regular file; no device/path argument from config.
                v.command([tool,'--offset=2048','-F','16','-n','W76RECEIPT',disk],root/'receipt-disk-create.log')
                b.write_json(root/'receipt-disk-owner.json',OWNER)
                print('PASS owned FAT16 receipt disk created; no VM boot');return 0
            b.require(b.decode_json(b.read_text(root/'receipt-disk-owner.json'))==OWNER and b.regular(disk).st_size==SIZE,'unrecognized receipt disk')
            b.require(args.verified_run and args.output,'verified run ID and fresh output required')
            b.require(v.re.fullmatch('[a-z0-9][a-z0-9-]{0,39}',args.verified_run),'invalid run ID')
            v.require_latest(root,args.verified_run)
            verification=b.decode_json(b.read_text(root/'runs'/args.verified_run/'verification/receipt.json'))
            launch=b.decode_json(b.read_text(root/'runs'/args.verified_run/'launch.json'))
            b.require(verification.get('status')=='PASS' and verification.get('qmp_guest_shutdown') is True and
                      any(str(disk) in arg for arg in launch['argv']),'verified shutdown for receipt-disk run required')
            out=b.argument_path(args.output);b.require(not out.exists() and out.parent.is_dir() and root not in out.parents,'fresh disjoint export output')
            tool=executable('mcopy');out.mkdir(mode=0o700)
            before=b.file_hash(disk)
            # Extract one fixed ZIP only, not guest-controlled filenames or an entire filesystem tree.
            v.command([tool,'-i',str(disk)+'@@1048576','::WORKER.ZIP',out/'WORKER.ZIP'],out/'mcopy.log')
            b.require(b.file_hash(disk)==before,'receipt media changed during offline read')
            unpack(out/'WORKER.ZIP',out/'receipts')
            b.write_json(out/'export.json',{'schema':'w76-worker-offline-export/1','status':'PASS','receipt_disk_before_after':before,
                'archive':b.file_hash(out/'WORKER.ZIP'),'tool':b.file_hash(Path(tool).resolve()),
                'claim':'safe bounded export only; run verify-image-worker.py independently'})
            print('PASS offline receipt export; no host mount or VM execution');return 0
    except (ValueError,OSError,KeyError,TypeError,zipfile.BadZipFile,subprocess.SubprocessError) as e:
        print('RESULT FAIL: '+str(e),file=sys.stderr);return 1


if __name__=='__main__':sys.exit(main())
