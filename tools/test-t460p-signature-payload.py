"""Exercise the M4.2-B.2 runner on a Linux host using pwsh and staged inputs."""
import argparse
from collections import Counter
import csv
import hashlib
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile


def read_rows(path, delimiter=","):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream, delimiter=delimiter))


def check_arguments(staged, output):
    primary = read_rows(staged / "operations.tsv", "\t")
    target = read_rows(staged / "target-win7.tsv", "\t")
    assert Counter(row["kind"] for row in primary) == {"wrapper": 4, "catalog": 6, "inf": 6, "sys": 8}
    assert target == [row for row in primary if row["kind"] in {"inf", "sys"}]
    expected_prefixes = {
        ("primary", "wrapper"): ["verify", "/pa", "/v"],
        ("primary", "catalog"): ["verify", "/kp", "/v"],
        ("primary", "inf"): ["verify", "/kp", "/v", "/c"],
        ("primary", "sys"): ["verify", "/kp", "/v", "/c"],
        ("target-win7", "inf"): ["verify", "/v", "/o", "2:6.1.7601", "/c"],
        ("target-win7", "sys"): ["verify", "/v", "/o", "2:6.1.7601", "/c"],
    }
    for group, plan in [("primary", primary), ("target-win7", target)]:
        generated = read_rows(output / f"{group}-arguments.csv")
        assert len(generated) == len(plan)
        for actual, row in zip(generated, plan, strict=True):
            argv = expected_prefixes[group, row["kind"]].copy()
            if row["catalog"] != "-":
                argv.append(str(staged / row["catalog"]))
            argv.append(str(staged / row["target"]))
            assert actual["id"] == row["id"]
            assert shlex.split(actual["arguments"]) == argv, actual
    print("PASS: all 38 generated argument lists, including paths with spaces")


def run_tests(staged, pwsh):
    runner = staged / "verify-t460p-signatures-b2.ps1"
    manifest = hashlib.sha256((staged / "SHA256SUMS").read_bytes()).hexdigest()

    def invoke(output, *options, expected=0):
        result = subprocess.run(
            [pwsh, "-NoLogo", "-NoProfile", "-File", str(runner), "-Output", str(output), *options],
            check=False, capture_output=True, text=True,
        )
        assert result.returncode == expected, (result.args, result.stdout, result.stderr)
        return result

    def preflight(payload, output, pin=manifest, expected=0):
        return invoke(output, "-CheckPayload", "-Payload", str(payload), "-ManifestSha256", pin, expected=expected)

    with tempfile.TemporaryDirectory(prefix="b2-test-", dir=staged.parent) as tmp:
        scratch = Path(tmp)
        media = scratch / "media with spaces"
        media.symlink_to(staged, target_is_directory=True)
        passed = scratch / "verified"
        preflight(media, passed)
        check_arguments(media, passed)
        assert not list(passed.rglob("*.invocation.txt"))

        selftest = scratch / "selftest"
        invoke(selftest, "-SelfTest")
        summary = (selftest / "summary.txt").read_text()
        assert "status=PASS" in summary and "passed=7" in summary
        assert [(r["status"], r["exit_code"]) for r in read_rows(selftest / "results.tsv", "\t")] == [
            ("PASS", "0"), ("FAIL", "1"), ("FAIL", "2"), ("FAIL", "37"), ("BLOCKED", ""),
        ]
        mixed = (selftest / "mixed-control-summary.txt").read_text()
        assert "primary_status=FAIL" in mixed and "target_win7_status=PASS" in mixed
        invoke(selftest, "-SelfTest", expected=1)
        assert (selftest / "summary.txt").read_text() == summary
        print("PASS: seven process/aggregate assertions, fresh-output enforcement")

        wrong_pin = scratch / "wrong-pin"
        preflight(media, wrong_pin, "0" * 64, expected=2)
        assert "Transfer manifest SHA-256 mismatch" in (wrong_pin / "run-error.txt").read_text(encoding="utf-8-sig")

        tampered = scratch / "tampered"
        # Link pristine inputs into the temporary tree, then replace only our directory entry.
        shutil.copytree(staged, tampered, copy_function=os.link)
        member = tampered / "payload/rst-ahci/iaStorF.sys"
        member.unlink()
        member.write_bytes(b"synthetic tamper\n")
        bad_input = scratch / "bad-input"
        preflight(tampered, bad_input, expected=2)
        assert "Input SHA-256 mismatch: payload/rst-ahci/iaStorF.sys" in (
            bad_input / "run-error.txt"
        ).read_text(encoding="utf-8-sig")
        for directory in (wrong_pin, bad_input):
            assert "status=BLOCKED" in (directory / "summary.txt").read_text()
            assert not list(directory.rglob("*.invocation.txt"))
        print("PASS: wrong manifest and modified SYS both blocked before a child invocation")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("staged", type=Path)
    parser.add_argument("--pwsh", default="pwsh")
    args = parser.parse_args()
    run_tests(args.staged.resolve(), args.pwsh)
