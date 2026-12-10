"""Exercise the receipt workflow using ordinary temporary files only."""
import hashlib
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile

TOOLS = Path(__file__).resolve().parent


def run(*args, expected):
    result = subprocess.run(args, text=True, capture_output=True)
    message = result.stdout + result.stderr
    if expected is None:
        assert result.returncode == 0, message
    else:
        assert result.returncode and expected in message, message


with tempfile.TemporaryDirectory() as temporary:
    work = Path(temporary)
    image = work / "test.qcow2"
    image.touch()
    output = work / "output"
    shell = ("bash", str(TOOLS / "extract-guest-receipts.sh"))
    fake_nbd = "/dev/nbd999999"
    good = ("--cold", str(image), fake_nbd, "2", "1234abcd1234abcd", str(output))
    run(*shell, "--help", expected=None)
    run(*shell, str(image), expected="--cold")
    run(*shell, *good, "W76-Test/../escape", expected="unsafe guest receipt directory")
    run(*shell, *good, "Windows/System32", expected="unsafe guest receipt directory")
    run(*shell, *good[:3], "0", *good[4:], "W76-Test", expected="positive partition")
    run(*shell, *good[:4], "bad-uuid", good[5], "W76-Test", expected="NTFS UUID")
    run(*shell, *good[:2], "/dev/sda", *good[3:], "W76-Test", expected="select an NBD device")
    run(*shell, "--cold", str(work / "absent.qcow2"), *good[2:], "W76-Test", expected="regular QCOW2")
    output.mkdir()
    run(*shell, *good, "W76-Test", expected="output already exists")
    output.rmdir()
    run(*shell, *good, "W76-Test", expected="NBD device unavailable")
    assert not output.exists()

    volume = work / "volume"
    receipt = volume / "W76-Test" / "run-1"
    receipt.mkdir(parents=True)
    output.mkdir()
    pack = (sys.executable, "-B", str(TOOLS / "archive-guest-receipts.py"), str(volume), str(output))
    run(*pack, "W76-Test/run-1", expected="no allowed receipt files")
    assert not (output / "guest-receipts.tar.gz").exists()
    (receipt / "data.exe").write_bytes(b"excluded")
    (volume / "unrelated.txt").write_bytes(b"excluded")
    (receipt / "alias.txt").symlink_to(volume / "unrelated.txt")
    (receipt / "alias-dir").symlink_to(work, target_is_directory=True)
    (volume / "W76-Escape").symlink_to(work, target_is_directory=True)
    run(*pack, "W76-Escape", expected="expected a real guest directory")
    (receipt / "stdout.txt").write_bytes(b"observed")
    (receipt / "stderr.txt").touch()
    (receipt / "SHA256SUMS").write_bytes(b"manifest")
    run(*pack, "W76-Test", "W76-Test/run-1", expected="duplicate receipt selection")
    run(*pack, "W76-Test/run-1", expected=None)
    bundle = output / "guest-receipts.tar.gz"
    with tarfile.open(bundle) as archive:
        assert archive.getnames() == [
            "W76-Test/run-1/SHA256SUMS", "W76-Test/run-1/stderr.txt", "W76-Test/run-1/stdout.txt"
        ]
    assert (output / "SHA256SUMS").read_text().split()[0] == hashlib.sha256(bundle.read_bytes()).hexdigest()
    assert len((output / "inventory.tsv").read_text().splitlines()) == 4
    run(*pack, "W76-Test/run-1", expected="File exists")

print("PASS: receipt arguments, unsafe paths, unavailable NBD, allowlist, empty rejection and archive integrity")

mock_command_vectors = r'''
source "$1"
image='/tmp/windows lab/test.qcow2'
partition=/dev/nbd0p2
mountpoint='/tmp/windows lab/receipts'
fuser() {
    if [[ $# != 1 || $1 != "$image" ]]; then echo 'wrong fuser argv' >&2; return 2; fi
    case "$mock_state" in
        busy) echo '1234'; return 0 ;;
        failed) echo 'open-file lookup failed' >&2; return 1 ;;
        *) return 1 ;;
    esac
}
ntfs-3g() {
    if [[ $# != 4 || $1 != -o || $2 != ro,norecover,nodev,nosuid,noexec ||
          $3 != "$partition" || $4 != "$mountpoint" ]]; then
        echo 'wrong ntfs-3g argv' >&2
        return 2
    fi
    echo 'mount argv accepted'
    [[ $mock_state != mount-failed ]]
}
mock_state=$2
check_closed
mount_receipt_volume
'''
for state, message in (
    ("ok", None),
    ("busy", "image in use or open-file check failed: 1234"),
    ("failed", "image in use or open-file check failed: open-file lookup failed"),
    ("mount-failed", "read-only NTFS mount without recovery failed: /dev/nbd0p2"),
):
    result = subprocess.run(
        ["bash", "-c", mock_command_vectors, "mock", str(TOOLS / "extract-guest-receipts.sh"), state],
        text=True, capture_output=True,
    )
    assert "wrong " not in result.stderr, result
    if message:
        assert result.returncode == 1 and message in result.stderr, result
    else:
        assert result.returncode == 0 and result.stdout == "mount argv accepted\n", result

print("PASS: exact fuser and ntfs-3g command vectors and failure paths")

# Source only the declarations. None of the NBD or mount setup can run here.
mock_cleanup = r'''
source "$1"
out=$2
mountpoint=$3
nbd=/dev/nbd999999
mounted=$4
connected=$5
unmount_exit=$6
findmnt() { return 1; }
umount() { echo unmount; return "$unmount_exit"; }
qemu-nbd() { echo disconnect; return 0; }
trap cleanup EXIT
exit "$7"
'''
with tempfile.TemporaryDirectory() as temporary:
    work = Path(temporary)
    for mounted, connected, unmount_exit, initial_exit, events, final_exit in (
        (0, 0, 0, 1, [], 1),
        (0, 1, 0, 1, ["disconnect"], 1),
        (1, 1, 0, 0, ["unmount", "disconnect"], 0),
        (1, 1, 1, 0, ["unmount"], 1),
    ):
        mountpoint = work / "mount"
        mountpoint.mkdir()
        result = subprocess.run(
            ["bash", "-c", mock_cleanup, "mock", str(TOOLS / "extract-guest-receipts.sh"),
             str(work), str(mountpoint), str(mounted), str(connected), str(unmount_exit), str(initial_exit)],
            text=True, capture_output=True,
        )
        assert (result.returncode, result.stdout.splitlines()) == (final_exit, events), result
        assert mountpoint.exists() == bool(unmount_exit)
        if unmount_exit:
            assert "unmount" in result.stderr
            mountpoint.rmdir()

print("PASS: mocked cleanup after attach and mount failures, successful extraction, and failed unmount")
