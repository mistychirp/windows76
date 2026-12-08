"""Exercise the real collector lifecycle with tiny mocked disk and VFS tools."""
import os, shutil, subprocess, tempfile
from pathlib import Path
src=Path(__file__).with_name("collect-win7-exports.sh").resolve()
with tempfile.TemporaryDirectory(prefix="w76-collector-") as temp:
    root=Path(temp)
    for mode in ("success","retain","extract-fail","check-fail","posthash-fail","headroom","bad-headroom"):
        work=root/mode
        (work/"tools").mkdir(parents=True)
        shutil.copyfile(src,work/"tools/collect-win7-exports.sh")
        (work/"lab/local").mkdir(parents=True)
        base=work/"lab/local/win7-baseline.qcow2"
        base.write_bytes(b"frozen")
        base.chmod(0o444)
        bin=work/"bin"
        bin.mkdir()
        mock = bin/"mock"
        mock.write_text("""#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
name=Path(sys.argv[0]).name
a=sys.argv[1:]
mode=os.environ['MODE']
if name=='df':
    print('mock 0 0 '+('20971519' if mode=='headroom' else 'unknown' if mode=='bad-headroom' else '20971520')+' 0% /')
elif name=='sha256sum':
    sys.stdin.read()
    flag=Path('hash-checked')
    if mode=='posthash-fail' and flag.exists(): sys.exit(1)
    flag.touch()
    print('baseline OK')
elif name=='qemu-img':
    if a[0]=='create': Path(a[-1]).write_bytes(b'overlay')
    if a[0]=='info':
        print(json.dumps([{'backing-filename-format':'qcow2'},{'filename':'lab/local/win7-baseline.qcow2'}]))
    if a[0]=='convert': Path(a[-1]).write_bytes(b'raw')
    if a[0]=='check' and mode=='check-fail': sys.exit(1)
elif name=='7z':
    if a[0]=='l': print('Path = 1.ntfs\\nSize = 100')
    elif '-so' in a: print('ntfs')
    else:
        if mode=='extract-fail': sys.exit(1)
        out=Path(next(x[2:] for x in a if x.startswith('-o')))
        folder=a[-1].split('/')[1]
        target=out/'Windows'/folder
        target.mkdir(parents=True)
        for f in ('kernel32.dll','apisetschema.dll','IPHLPAPI.DLL'): (target/f).touch()
""")
        mock.chmod(0o755)
        for name in ("df","sha256sum","qemu-img","7z"):
            (bin/name).symlink_to(mock)
        env=dict(os.environ,PATH=str(bin)+":"+os.environ["PATH"],MODE=mode,W76_KEEP_RAW=str(int(mode=="retain")))
        result=subprocess.run(["bash","tools/collect-win7-exports.sh"],cwd=work,env=env,capture_output=True,text=True)
        out=work/"build/m2/dependency-inventory/stock"
        assert (result.returncode==0)==(mode in ("success","retain")),(mode,result.stderr)
        assert base.read_bytes()==b"frozen"
        if mode in ("headroom","bad-headroom"):
            assert not out.exists() and not (work/"hash-checked").exists()
        else:
            assert (out/"offline.qcow2").read_bytes()==b"overlay"
            assert all((out/f).exists()==(mode!="success") for f in ("disk.raw","windows.ntfs"))
            assert (out/"scratch-cleanup.txt").exists()==(mode=="success")
            if mode != "extract-fail":
                assert (out/"files/Windows/System32/kernel32.dll").exists()
        print(mode,"PASS")
