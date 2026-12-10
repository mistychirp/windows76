#!/usr/bin/env python3
"""Host-only PowerShell lifecycle checks using synthetic non-executable payloads."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


def main(pwsh):
    repo = Path(__file__).resolve().parent.parent
    with tempfile.TemporaryDirectory(prefix='w76-dp0-test-') as temp:
        root = Path(temp)
        kit = root/'kit'
        kit.mkdir()
        shutil.copyfile(repo/'lab/developer-preview.ps1', kit/'developer-preview.ps1')
        (kit/'DP0.json').write_text(json.dumps({'schema':1}))
        (kit/'app.txt').write_bytes(b'synthetic payload, no executable')
        (kit/'notepad++.exe').write_bytes(b'synthetic name regression, not executable')
        manifest = ''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.name+'\n' for p in sorted(kit.iterdir()))
        (kit/'SHA256SUMS').write_text(manifest)
        pin = hashlib.sha256(manifest.encode()).hexdigest()
        env = dict(os.environ, LOCALAPPDATA=str(root/'profile'))
        (root/'profile').mkdir()
        def run(action, expected=0, digest=pin):
            result = subprocess.run([pwsh,'-NoProfile','-NonInteractive','-File',str(kit/'developer-preview.ps1'),
                                     '-Action',action,'-ExpectedManifest',digest],env=env,capture_output=True,text=True,timeout=30)
            if result.returncode != expected:
                raise AssertionError((action,result.returncode,result.stdout,result.stderr))
        run('uninstall',1)
        smoke = subprocess.run([pwsh,'-NoProfile','-NonInteractive','-File',str(repo/'lab/developer-preview-smoke.ps1'),
                                '-Output',str(root)],env=env,capture_output=True,text=True,timeout=30)
        assert smoke.returncode == 1 and 'RESULT FAIL:' in smoke.stderr, (smoke.returncode,smoke.stderr)
        run('verify',1,'0'*64)
        run('verify')
        run('install')
        target = root/'profile/Windows76/DeveloperPreview0'
        assert (target/'app.txt').read_bytes() == b'synthetic payload, no executable'
        run('install',1)
        (target/'user.txt').write_bytes(b'preserve me')
        run('uninstall')
        assert not target.exists()
        retired, = (root/'profile/Windows76').glob('DeveloperPreview0-retired-*')
        assert (retired/'user.txt').read_bytes() == b'preserve me'
        run('install')
        (kit/'app.txt').write_bytes(b'tampered')
        run('verify',1)
        print('PASS: pin rejection, verify, install, no-overwrite, data-preserving retirement, reinstall, tamper rejection')
        print('Host PowerShell only: Windows 7 PS2, native apps, and VM execution NOT RUN')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('pwsh')
    main(parser.parse_args().pwsh)
