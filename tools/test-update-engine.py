#!/usr/bin/env python3
"""Focused host tests for the native update core; never executes Windows apps."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ENGINE = None


def sha(data):
    return hashlib.sha256(data).hexdigest()


class EngineTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='w76update-test-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root/'Windows76'
        self.dp0 = self.home/'DeveloperPreview0'
        (self.dp0/'Apps/Editor').mkdir(parents=True)
        files = {'DP0.json':b'{"schema":1}', 'Apps/Editor/notepad++.exe':b'synthetic DP0, not executable',
                 'Apps/Editor/doLocalConf.xml':b''}
        for name, data in files.items():
            (self.dp0/name).write_bytes(data)
        self.dp0manifest = ''.join(sha(data)+'  '+name+'\n' for name,data in files.items()).encode()
        (self.dp0/'SHA256SUMS').write_bytes(self.dp0manifest)
        self.dp0pin = sha(self.dp0manifest)
        (self.dp0/'Apps/Editor/config.xml').write_bytes(b'USER-CONFIG')
        self.pkg = self.root/'w76dpi.w76pkg'
        (self.pkg/'app').mkdir(parents=True)
        self.payload = {'app/notepad++.exe':b'synthetic instrumented editor', 'app/w76dpi.dll':b'synthetic DLL'}
        for name,data in self.payload.items():
            (self.pkg/name).write_bytes(data)
        self.metadata = 'W76PKG 1\ncomponent w76dpi\nversion 0.1.0\narch amd64\nbaseline win7-sp1-amd64-m2.9\nrequires dp0 0.0.0\n'
        self.manifest = self.metadata + ''.join('file '+sha(data)+' '+str(len(data))+' '+name+'\n' for name,data in self.payload.items())
        self.set_manifest(self.manifest)

    def set_manifest(self, text):
        (self.pkg/'manifest.txt').write_text(text)
        self.pin = sha(text.encode())

    def run_engine(self, *args, code=0, phase=None):
        env = dict(os.environ, W76UPDATE_TEST_HOME=str(self.home))
        env.pop('W76UPDATE_FAILPOINT',None)
        if phase:
            env['W76UPDATE_FAILPOINT'] = phase
        run = subprocess.run([ENGINE,*args],env=env,capture_output=True,text=True,timeout=20)
        self.assertEqual(run.returncode,code,(args,run.stdout,run.stderr))
        return run.stdout

    def adopt(self):
        self.run_engine('adopt',self.dp0pin)

    def test_adopt_install_rollback_reinstall(self):
        self.adopt()
        self.run_engine('inspect',str(self.pkg),self.pin)
        self.run_engine('install',str(self.pkg),self.pin)
        self.assertIn('current='+self.pin,self.run_engine('status'))
        self.run_engine('install',str(self.pkg),self.pin,code=1)
        self.run_engine('rollback')
        self.assertIn('current=none',self.run_engine('status'))
        self.run_engine('install',str(self.pkg),self.pin)
        self.assertEqual((self.dp0/'Apps/Editor/config.xml').read_bytes(),b'USER-CONFIG')
        self.assertEqual((self.dp0/'SHA256SUMS').read_bytes(),self.dp0manifest)

    def test_unadopted_and_invalid_commands(self):
        self.run_engine('install',str(self.pkg),self.pin,code=1)
        self.run_engine('rollback',code=1)
        self.run_engine('unexpected',code=1)
        self.run_engine('adopt','0'*64,code=1)

    def test_sha256_block_boundaries(self):
        rows = self.dp0manifest.decode()
        for length in (0,1,55,56,63,64,65,1000,65536,1000000):
            data = b'a'*length
            name = 'hash-test-'+str(length)+'.dat'
            (self.dp0/name).write_bytes(data)
            rows += sha(data)+'  '+name+'\n'
        (self.dp0/'SHA256SUMS').write_text(rows)
        self.run_engine('adopt',sha(rows.encode()))

    def test_wrong_package_pin(self):
        self.adopt()
        self.run_engine('inspect',str(self.pkg),'0'*64,code=1)

    def test_modified_dp0(self):
        (self.dp0/'Apps/Editor/notepad++.exe').write_bytes(b'changed')
        self.run_engine('adopt',self.dp0pin,code=1)

    def test_invalid_metadata(self):
        self.adopt()
        for old,new in [('W76PKG 1','W76PKG 2'),('arch amd64','arch x86'),
                        ('requires dp0 0.0.0','requires dp0 9.0.0'),('version 0.1.0','version 1.0.0'),
                        ('baseline win7-sp1-amd64-m2.9','baseline unsupported')]:
            with self.subTest(new=new):
                self.set_manifest(self.manifest.replace(old,new))
                self.run_engine('inspect',str(self.pkg),self.pin,code=1)

    def test_bad_paths_and_duplicate(self):
        self.adopt()
        for path in ['../outside','/absolute','app/../outside','app\\bad','app/file:stream','app/CON.txt','app/trailing.','app//bad']:
            with self.subTest(path=path):
                self.set_manifest(self.manifest+'file '+'0'*64+' 0 '+path+'\n')
                self.run_engine('inspect',str(self.pkg),self.pin,code=1)
        for duplicate in (self.manifest.splitlines()[-1], self.manifest.splitlines()[-1].replace('app/w76dpi.dll','APP/W76DPI.DLL')):
            self.set_manifest(self.manifest+duplicate+'\n')
            self.run_engine('inspect',str(self.pkg),self.pin,code=1)

    def test_unexpected_and_tampered_files(self):
        self.adopt()
        (self.pkg/'app/extra.txt').write_bytes(b'extra')
        self.run_engine('inspect',str(self.pkg),self.pin,code=1)
        (self.pkg/'app/extra.txt').unlink()
        (self.pkg/'app/w76dpi.dll').write_bytes(b'tampered')
        self.run_engine('inspect',str(self.pkg),self.pin,code=1)

    def test_symlink_and_hardlink(self):
        self.adopt()
        (self.pkg/'app/extra').symlink_to('/etc/passwd')
        self.run_engine('inspect',str(self.pkg),self.pin,code=1)
        (self.pkg/'app/extra').unlink()
        os.link(self.pkg/'app/w76dpi.dll',self.root/'alias')
        self.run_engine('inspect',str(self.pkg),self.pin,code=1)

    def test_interruptions(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin,phase='after-stage',code=97)
        self.run_engine('recover')
        self.assertIn('current=none',self.run_engine('status'))
        self.run_engine('install',str(self.pkg),self.pin,phase='after-journal',code=97)
        self.run_engine('recover')
        self.assertIn('current=none',self.run_engine('status'))
        self.run_engine('install',str(self.pkg),self.pin,phase='after-commit',code=97)
        self.run_engine('recover')
        self.assertIn('current='+self.pin,self.run_engine('status'))
        self.run_engine('rollback')
        self.run_engine('recover')
        self.assertIn('current=none',self.run_engine('status'))

    def test_recover_invalid_committed_revision(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin,phase='after-commit',code=97)
        (self.home/'UpdateEngine/revisions'/self.pin/'app/w76dpi.dll').write_bytes(b'incomplete disk write')
        self.run_engine('recover')
        self.assertIn('current=none',self.run_engine('status'))

    def test_rollback_from_damaged_active_revision(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin)
        (self.home/'UpdateEngine/revisions'/self.pin/'app/w76dpi.dll').write_bytes(b'damaged')
        self.run_engine('status',code=1)
        self.run_engine('rollback')
        self.assertIn('current=none',self.run_engine('status'))
        self.run_engine('rollback',code=1)

    def test_corrupt_state_rejected(self):
        self.adopt()
        (self.home/'UpdateEngine/state.txt').write_text('corrupt\n')
        self.run_engine('status',code=1)

    def test_workspace_isolation_and_absent_provider(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin)
        # Host builds prepare the real workspace but refuse Windows app execution.
        self.run_engine('launch','--opt-in',code=1)
        self.run_engine('launch','--fallback',code=1)
        user = self.home/'UpdateEngine/UserData'
        active = user/(self.pin+'-opt-in')
        fallback = user/(self.pin+'-fallback')
        self.assertTrue((active/'w76dpi.dll').exists())
        self.assertFalse((fallback/'w76dpi.dll').exists())
        self.assertEqual((active/'config.xml').read_bytes(),b'USER-CONFIG')
        (active/'config.xml').write_bytes(b'CHANGED IN OPTIONAL APP')
        self.assertEqual((self.dp0/'Apps/Editor/config.xml').read_bytes(),b'USER-CONFIG')
        (active/'doLocalConf.xml').unlink()
        self.run_engine('launch','--opt-in',code=1)

    def test_linked_original_config_rejected(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin)
        (self.dp0/'Apps/Editor/config.xml').unlink()
        (self.dp0/'Apps/Editor/config.xml').symlink_to('/etc/passwd')
        self.run_engine('launch','--opt-in',code=1)
        self.assertFalse((self.home/'UpdateEngine/UserData'/(self.pin+'-opt-in')).exists())

    def test_launch_requires_explicit_optin(self):
        self.adopt()
        self.run_engine('install',str(self.pkg),self.pin)
        self.run_engine('launch','implicit',code=1)


if __name__ == '__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('engine')
    args=cli.parse_args()
    ENGINE=str(Path(args.engine).resolve())
    unittest.main(argv=['test-update-engine'])
