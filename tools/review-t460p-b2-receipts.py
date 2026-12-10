"""Independently audit the private REFERENCE B.2 receipts without unpacking them."""
import argparse
import csv
import hashlib
from pathlib import Path
import re
from zipfile import ZipFile

ARCHIVE = "c40cb652e158c568d34d273c3a217f83208bee73bae0f5d35c9221ad9bb66c7a"
MANIFEST = {
    "SHA256SUMS": "17233c60c348728e0751c6e6e0277bfacf1aef31753d551b64d9be3366527c1d",
    "operations.tsv": "801a766d2c7d312d17869aaf46aeeab813ee4612bdd31be90a966c110c08e06a",
    "target-win7.tsv": "e67c4d0c10d42c1c3320be38b040377847c3bb3f1ec89713e7efd957779b6d10",
}
TOOL = "0d0189af3356554a462c2a60d0d59f6006b68d743f5c0cc93c530b083706f075"
MEDIA = r"\\VBOXSVR\W76DriverSigB2" + "\\"


def require(condition, label):
    if not condition:
        raise ValueError(f"Receipt verification failed: {label}")


def key_values(text):
    return dict(line.split("=", 1) for line in text.splitlines() if "=" in line)


def review(archive):
    body = archive.read_bytes()
    require(len(body) == 73814 and hashlib.sha256(body).hexdigest() == ARCHIVE, "archive size and SHA-256")
    with ZipFile(archive) as zf:
        names = {name.replace("\\", "/"): name for name in zf.namelist()}
        require(len(zf.infolist()) == len(names) == 207 and zf.testzip() is None, "ZIP entries and CRCs")

        def read(name):
            return zf.read(names[name])

        def txt(name):
            return read(name).decode("utf-8-sig")

        def rows(path, delimiter="\t"):
            return list(csv.DictReader(txt(path).splitlines(), delimiter=delimiter))

        def summary(path, group, passed, count, status):
            require(key_values(txt(path + "/summary.txt")) == {
                "status": status, "group": group, "passed": str(passed), "required": str(count),
            }, path + " summary")

        for file, pin in MANIFEST.items():
            require(hashlib.sha256(read("verification/" + file)).hexdigest() == pin, file + " pin")
        env = key_values(txt("verification/environment.txt"))
        require(env["tool_sha256"] == TOOL and env["tool_product_version"] == "10.0.26100.9457", "SignTool identity")
        require(env["os"] == "Microsoft Windows 11 Pro 10.0.26300 build=26300 architecture=64-bit"
                and env["powershell"] == "5.1.26100.9818", "OS and PowerShell")
        trust = txt("verification/trust-context.txt").splitlines()
        require("os_update_build_revision=9974" in trust, "build revision")
        require(sum(line.startswith("sdk_companion ") for line in trust) == 8, "SDK companion receipts")
        for location in ("LocalMachine", "CurrentUser"):
            for name in ("Root", "CA", "Disallowed"):
                require(f"{location} {name} certificate thumbprints" in trust, f"{location} {name} receipt")
        require(env["manifest_sha256"] == env["expected_manifest_sha256"] == MANIFEST["SHA256SUMS"], "guest preflight")

        summary("selftest", "synthetic", 7, 7, "PASS")
        summary("selftest/primary", "primary", 1, 2, "FAIL")
        summary("selftest/target-win7", "target-win7", 1, 1, "PASS")
        for code in (0, 1, 2, 37):
            stem = f"selftest/synthetic-{code:02d}"
            require(txt(stem + ".exit.txt").strip() == str(code)
                    and txt(stem + ".stdout.txt").strip() == "SYNTH_OUT"
                    and txt(stem + ".stderr.txt").strip() == "SYNTH_ERR", stem)
        require(bool(read("selftest/synthetic-missing-exe.launch-error.txt")), "synthetic launch failure")
        require(key_values(txt("verification/summary.txt")) == {
            "primary_status": "PASS", "primary_exit": "0", "target_win7_status": "PASS", "target_win7_exit": "0",
        }, "verification aggregate")
        help_stem = "verification/verify-help"
        help_inv = key_values(txt(help_stem + ".invocation.txt"))
        require(help_inv["executable"] == env["tool_path"] and help_inv["arguments"] == "verify /?"
                and txt(help_stem + ".exit.txt").strip() == "0"
                and "/kp" in (txt(help_stem + ".stdout.txt") + txt(help_stem + ".stderr.txt")), "SignTool help")

        digests = {}
        for group, plan_name, count in (("primary", "operations.tsv", 24), ("target-win7", "target-win7.tsv", 14)):
            plan = rows("verification/" + plan_name)
            args = rows(f"verification/{group}-arguments.csv", ",")
            results = rows(f"verification/{group}/results.tsv")
            require(len(plan) == len(args) == len(results) == count, group + " row count")
            summary("verification/" + group, group, count, count, "PASS")
            for row, arg, result in zip(plan, args, results, strict=True):
                op_id = row["id"]
                stem = f"verification/{group}/{op_id}"
                target = MEDIA + row["target"].replace("/", "\\")
                catalog = MEDIA + row["catalog"].replace("/", "\\")
                flags = "verify /v /o 2:6.1.7601" if group == "target-win7" else {
                    "wrapper": "verify /pa /v", "catalog": "verify /kp /v",
                    "inf": "verify /kp /v", "sys": "verify /kp /v",
                }[row["kind"]]
                if row["catalog"] != "-":
                    flags += f' /c "{catalog}"'
                expected = f'{flags} "{target}"'
                invocation = key_values(txt(stem + ".invocation.txt"))
                require(arg == {"id": op_id, "arguments": expected} and invocation["arguments"] == expected
                        and invocation["executable"] == env["tool_path"]
                        and invocation["started_utc"] <= invocation["finished_utc"], stem + " invocation")
                require(result == {"id": op_id, "status": "PASS", "exit_code": "0"}
                        and txt(stem + ".exit.txt").strip() == "0"
                        and not read(stem + ".stderr.txt"), stem + " exit and stderr")
                stdout = txt(stem + ".stdout.txt").splitlines()
                for line in ("Number of files successfully Verified: 1", "Number of warnings: 0", "Number of errors: 0",
                             "Verifying: " + target, "Successfully verified: " + target):
                    require(line in stdout, stem + " output " + line.split(":")[0])
                if row["catalog"] != "-":
                    require("File is signed in catalog: " + catalog in stdout, stem + " catalog")
                    hashes = [line for line in stdout if re.fullmatch(r"Hash of file \(sha\d+\): [A-F0-9]+", line)]
                    require(len(hashes) == 1, stem + " member digest")
                    if group == "primary":
                        digests[op_id] = (target, catalog, hashes[0])
                    else:
                        require(digests[op_id] == (target, catalog, hashes[0]), stem + " cross-group digest")
        require(len(digests) == 14, "member digest count")
    print("PASS: ZIP 207 entries, pinned plans, self-test 7/7, operations 24/24 + 14/14, 14 matching member digests")
    print("PASS: all 38 argv, process exits, successful stdout and empty stderr; tool/help/environment receipts")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    review(parser.parse_args().archive)
