#!/usr/bin/env python3
"""Maintainer-only ThinkPad M5.3-B prepare/launch/verify. Never run on agent host."""
import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess

NAMES = ['win7-dp1-lab-01.qcow2', 'win7-dp0-lab-01.qcow2',
         'win7-m2-updated-baseline-staging.qcow2', 'win7-baseline.qcow2']
CHILD = 'win7-dp1-vxkex-lab-01.qcow2'
BROWSER_PIN = '518022668cb4881b848ac72fe5cdecf2505060f5dfc870245d5a893d82c5e2a4'
BIOS_PIN = 'ae6f6aa973aaccc143f57aa960fb035fd9de4daee4ad0cd713322f8c259e7650'
PROFILE = 'pc-i440fx-11.1-kvm-host-4cpu-8192-SeaBIOS-std-gtk-nic-none'


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def write(path, data):
    with path.open('x', encoding='utf-8') as stream:
        stream.write(data)


def command(args, dest):
    result = subprocess.run([str(a) for a in args], capture_output=True, text=True)
    write(dest, result.stdout + result.stderr)
    require(result.returncode == 0, 'command failed; retain ' + str(dest))
    return result.stdout


def validate_chain(rows, directory, child=False):
    names = ([CHILD] if child else []) + NAMES
    require(len(rows) == len(names), 'unexpected backing chain length')
    sizes = set()
    for row, name in zip(rows, names):
        require(row.get('format') == 'qcow2', 'chain must be QCOW2 throughout')
        require(Path(row['filename']).resolve() == (directory / name).resolve(), 'wrong chain member: ' + name)
        require(not row.get('snapshots'), 'internal snapshots require separate review')
        require(not row.get('encrypted', False), 'encrypted image requires separate review')
        require(row.get('virtual-size', 0) > 0, 'invalid virtual size')
        sizes.add(row['virtual-size'])
    require(len(sizes) == 1, 'chain virtual-size mismatch')


def offline():
    # Conservative maintenance window: refuse any visible QEMU-system process,
    # even an unrelated VM. No claim this replaces maintainer shutdown evidence.
    ps = subprocess.check_output(['ps', '-eo', 'comm='], text=True)
    require(not any(line.strip().startswith(('qemu-system', 'qemu-kvm')) for line in ps.splitlines()),
            'QEMU process present: shut down and establish exclusive maintenance window')


def chain(disk, out):
    return json.loads(command(['qemu-img', 'info', '--output=json', '--backing-chain', disk], out))


def clean_receipt(path):
    require(path.is_file() and path.stat().st_size < 1024 * 1024, 'shutdown receipt required')
    require(path.read_text().strip(), 'empty shutdown receipt')


def safe_path(path):
    require(not any(c in str(path) for c in ',\n\r'), 'unsupported path characters')


def main(args, repo=Path('/home/misty/windows76')):
    directory = repo / 'lab/local'
    parent, child = directory / NAMES[0], directory / CHILD
    evidence = args.evidence.absolute()
    require(evidence.is_dir(), 'create a fresh evidence directory first')
    for p in (directory, evidence):
        safe_path(p)
    # Cooperative script lock only; unrelated QEMU launchers do not honor it.
    with (evidence / 'host-workflow.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        offline()
        require(os.geteuid() != 0, 'run as maintainer, not root')
        if args.action == 'prepare':
            require(args.confirm_clean_shutdown and args.approve_freeze_dp1,
                    'requires explicit clean-shutdown attestation and DP1 freeze approval')
            clean_receipt(args.shutdown_receipt)
            require(not child.exists() and not child.is_symlink(), 'child already exists; never overwrite')
            for name in NAMES:
                p = directory / name
                require(p.is_file() and not p.is_symlink(), 'missing/nonregular image ' + name)
            require(shutil.disk_usage(directory).free >= 8 * 1024**3, 'need at least 8 GiB free')
            command(['qemu-img', '--version'], evidence / 'qemu-img-version.txt')
            rows = chain(parent, evidence / 'before-chain.json')
            validate_chain(rows, directory)
            for name in NAMES[1:]:
                require((directory / name).stat().st_mode & 0o222 == 0, 'ancestor must already be read-only: ' + name)
            command(['qemu-img', 'check', parent], evidence / 'parent-check.txt')
            before = parent.stat()
            write(evidence / 'prepare-authorization.json', json.dumps({
                'clean_shutdown_attested': True, 'shutdown_receipt_sha256': digest(args.shutdown_receipt),
                'shutdown_receipt': args.shutdown_receipt.read_text(), 'parent': str(parent),
                'old_mode': oct(stat.S_IMODE(before.st_mode)), 'warning': 'maintenance window required; no software proof of normal shutdown'
            }, indent=2) + '\n')
            # Deliberate authorized metadata change, no guest-sector modification.
            parent.chmod(stat.S_IMODE(before.st_mode) & ~0o222)
            require(parent.stat().st_mode & 0o222 == 0, 'DP1 did not become read-only')
            pin = digest(parent)
            write(evidence / 'dp1-parent.sha256', pin + '\n')
            require(parent.stat().st_size == before.st_size and parent.stat().st_mtime_ns == before.st_mtime_ns,
                    'parent changed during freeze/hash')
            # Reserve exclusively; qemu-img initializes only our newly reserved file.
            with child.open('xb'):
                pass
            command(['qemu-img', 'create', '-f', 'qcow2', '-F', 'qcow2', '-b', parent.resolve(), child],
                    evidence / 'child-create.txt')
            rows = chain(child, evidence / 'prepared-chain.json')
            validate_chain(rows, directory, child=True)
            write(evidence / 'prepared.json', json.dumps({'parent_sha256': pin, 'child': str(child),
                  'directory': str(directory.resolve()), 'profile_confirmation_required': PROFILE}, indent=2) + '\n')
            print('PREPARED: parent frozen and hashed; new disposable child. No VM launched.')
        elif args.action == 'launch':
            prepared = json.loads((evidence / 'prepared.json').read_text())
            require(args.confirm_profile == PROFILE, 'confirm this matches actual accepted DP1 hardware/firmware profile; otherwise STOP')
            require(args.confirm_experimental_boot, 'explicit maintainer experimental-child boot confirmation required')
            require(prepared['child'] == str(child) and prepared['directory'] == str(directory.resolve()), 'wrong prepared guest')
            for name in NAMES:
                require((directory / name).stat().st_mode & 0o222 == 0, 'backing image writable')
            validate_chain(chain(child, evidence / 'launch-chain.json'), directory, child=True)
            require(digest(parent) == prepared['parent_sha256'], 'frozen DP1 parent hash changed')
            require(args.backend_sha256 and len(args.backend_sha256) == 64, 'independently supplied backend ISO pin required')
            for p, pin in ((args.browser_iso, BROWSER_PIN), (args.backend_iso, args.backend_sha256)):
                safe_path(p)
                require(p.is_file() and p.stat().st_mode & 0o222 == 0 and digest(p) == pin, 'media pin/protection mismatch')
            qemu = Path(shutil.which('qemu-system-x86_64') or '')
            require(qemu.is_file(), 'QEMU unavailable')
            bios = qemu.resolve().parent.parent / 'share/qemu/bios-256k.bin'
            require(bios.is_file() and digest(bios) == BIOS_PIN, 'firmware differs from accepted profile')
            run = evidence / 'run'
            run.mkdir()  # one launch only; no log overwrite
            argv = [str(qemu), '-no-user-config', '-nodefaults', '-machine', 'pc-i440fx-11.1',
                    '-accel', 'kvm', '-cpu', 'host', '-smp', '4', '-m', '8192', '-bios', str(bios),
                    '-nic', 'none', '-vga', 'std', '-display', 'gtk', '-serial', 'file:' + str(run / 'serial.log'),
                    '-monitor', 'none', '-qmp', 'unix:' + str(run / 'qmp.sock') + ',server=on,wait=off',
                    '-drive', 'file=' + str(child) + ',format=qcow2,if=ide,index=0',
                    '-drive', 'file=' + str(args.browser_iso.absolute()) + ',format=raw,if=ide,index=2,media=cdrom,readonly=on',
                    '-drive', 'file=' + str(args.backend_iso.absolute()) + ',format=raw,if=ide,index=3,media=cdrom,readonly=on',
                    '-boot', 'order=c']
            write(run / 'argv.json', json.dumps(argv, indent=2) + '\n')
            command([qemu, '--version'], run / 'qemu-version.txt')
            print('Experimental child only; NIC none. Boot is NOT installer approval. Use normal guest shutdown.')
            with (run / 'qemu.log').open('x') as log:
                rc = subprocess.run(argv, stdout=log, stderr=subprocess.STDOUT).returncode
            write(run / 'qemu-exit.txt', str(rc) + '\n')
            require(rc == 0, 'QEMU failed: preserve receipts; no automatic recovery/repair')
            print('QEMU exited. Normal shutdown still requires maintainer observation; run verify separately.')
        else:
            require(args.confirm_clean_shutdown, 'confirm normal experimental guest shutdown')
            clean_receipt(args.shutdown_receipt)
            write(evidence / 'child-shutdown.json', json.dumps({'clean_shutdown_attested': True,
                  'receipt': args.shutdown_receipt.read_text(), 'sha256': digest(args.shutdown_receipt)}, indent=2) + '\n')
            require((evidence / 'run/qemu-exit.txt').read_text().strip() == '0', 'successful recorded QEMU exit required')
            prepared = json.loads((evidence / 'prepared.json').read_text())
            require(digest(parent) == prepared['parent_sha256'], 'DP1 parent hash changed')
            for name in NAMES:
                require((directory / name).stat().st_mode & 0o222 == 0, 'backing protection changed')
            validate_chain(chain(child, evidence / 'after-chain.json'), directory, child=True)
            command(['qemu-img', 'check', child], evidence / 'child-check.txt')
            write(evidence / 'verified.txt', 'PASS recorded parent hash/protection, chain, QCOW2 check and QEMU exit; clean shutdown maintainer-attested\n')
            print('Host checks PASS; application/install outcomes require guest receipt review. Child retained, never merged.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['prepare', 'launch', 'verify'])
    parser.add_argument('--evidence', type=Path, required=True)
    parser.add_argument('--shutdown-receipt', type=Path)
    parser.add_argument('--confirm-clean-shutdown', action='store_true')
    parser.add_argument('--approve-freeze-dp1', action='store_true')
    parser.add_argument('--confirm-profile')
    parser.add_argument('--confirm-experimental-boot', action='store_true')
    parser.add_argument('--browser-iso', type=Path)
    parser.add_argument('--backend-iso', type=Path)
    parser.add_argument('--backend-sha256')
    args = parser.parse_args()
    try:
        if args.action in ('prepare', 'verify'):
            require(args.shutdown_receipt is not None, '--shutdown-receipt required')
        if args.action == 'launch':
            require(args.browser_iso is not None and args.backend_iso is not None, 'both read-only media required')
        main(args)
    except (ValueError, OSError, subprocess.SubprocessError) as error:
        parser.exit(1, 'RESULT FAIL: ' + str(error) + '\n')
