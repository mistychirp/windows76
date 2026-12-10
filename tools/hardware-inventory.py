#!/usr/bin/env python3
"""Read-only, allowlisted Linux hardware inventory; never requires root."""
import argparse
import datetime
import hashlib
import json
import os
import pathlib
import platform
import shutil
import subprocess


def text(path):
    try:
        return path.read_text(errors="replace").strip()
    except OSError:
        return None


def fields(path, names):
    return {name: text(path / name) for name in names}


def collect(sys=pathlib.Path("/sys")):
    """Only explicitly named attributes are read; symlink targets are not emitted."""
    pci = []
    for dev in sorted((sys / "bus/pci/devices").glob("*")):
        row = fields(dev, ("vendor", "device", "subsystem_vendor", "subsystem_device",
                           "class", "revision", "modalias", "boot_vga"))
        row["address"] = dev.name
        row["linux_driver"] = (dev / "driver").resolve().name if (dev / "driver").exists() else None
        pci.append(row)
    usb = []
    for dev in sorted((sys / "bus/usb/devices").glob("*")):
        if (dev / "idVendor").exists():
            row = fields(dev, ("idVendor", "idProduct", "bcdDevice", "bDeviceClass",
                               "bDeviceSubClass", "bDeviceProtocol", "speed"))
            row["port"] = dev.name
            usb.append(row)
    storage = []
    for dev in sorted((sys / "class/block").glob("*")):
        if (dev / "partition").exists() or dev.name.startswith(("loop", "ram", "zram", "dm-", "md")):
            continue
        row = fields(dev, ("size", "removable", "ro"))
        row.update({"linux_name": dev.name, "size_unit": "512-byte sectors",
                    "vendor": text(dev / "device/vendor"), "model": text(dev / "device/model"),
                    "rotational": text(dev / "queue/rotational")})
        storage.append(row)
    displays = []
    for dev in sorted((sys / "class/drm").glob("card*-*")):
        if (dev / "status").exists():
            displays.append({"connector": dev.name, **fields(dev, ("status", "enabled", "modes"))})
    audio = []
    # Codec vendor/subsystem IDs are necessary to distinguish board audio revisions.
    for codec in sorted(pathlib.Path("/proc/asound").glob("card*/codec#*")) if sys == pathlib.Path("/sys") else []:
        content = text(codec)
        if content:
            audio.append([line for line in content.splitlines() if line.startswith(
                ("Codec:", "Vendor Id:", "Subsystem Id:", "Revision Id:"))])
    acpi = []
    for dev in sorted((sys / "bus/acpi/devices").glob("*")):
        hid = text(dev / "hid")
        if hid:
            acpi.append({"hid": hid, "modalias": text(dev / "modalias"), "status": text(dev / "status")})
    dmi = fields(sys / "class/dmi/id", ("sys_vendor", "product_name", "product_version",
                "board_vendor", "board_name", "board_version", "bios_vendor", "bios_version", "bios_date"))
    return {"pci": pci, "usb": usb, "storage": storage, "displays": displays,
            "audio_codecs": audio, "acpi": acpi, "dmi": dmi,
            "current_boot_uefi": (sys / "firmware/efi").exists(),
            "firmware_capability_note": "Current boot mode does not establish CSM availability or Secure Boot state."}


def command(args):
    if not shutil.which(args[0]):
        return {"status": "BLOCKED", "reason": "command unavailable", "command": args}
    try:
        run = subprocess.run(args, capture_output=True, text=True, timeout=30, check=False,
                             env={"PATH": os.environ.get("PATH", ""), "LC_ALL": "C"})
        return {"status": "PASS" if run.returncode == 0 else "FAIL", "command": args,
                "exit": run.returncode, "stdout": run.stdout, "stderr": run.stderr}
    except (OSError, subprocess.TimeoutExpired) as error:
        return {"status": "BLOCKED", "command": args, "reason": type(error).__name__}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("label", choices=("t460p", "desktop"))
    parser.add_argument("output", type=pathlib.Path, help="new private directory (must not exist)")
    args = parser.parse_args()
    try:
        args.output.mkdir(mode=0o700, parents=False, exist_ok=False)
    except OSError as error:
        parser.error("output must be a new writable directory: " + error.strerror)
    cpu = []
    cpuinfo = text(pathlib.Path("/proc/cpuinfo")) or ""
    for line in cpuinfo.splitlines():
        key, sep, value = line.partition(":")
        if sep and key.strip() in ("vendor_id", "model name", "cpu family", "model", "stepping"):
            item = (key.strip(), value.strip())
            if item not in cpu:
                cpu.append(item)
    meminfo = text(pathlib.Path("/proc/meminfo")) or ""
    memory = next((line for line in meminfo.splitlines() if line.startswith("MemTotal:")), None)
    os_release = {}
    for line in (text(pathlib.Path("/etc/os-release")) or "").splitlines():
        key, sep, value = line.partition("=")
        if sep and key in ("ID", "VERSION_ID", "BUILD_ID"):
            os_release[key] = value.strip('"')
    report = {"schema": 1, "label": args.label, "os_release": os_release,
              "collected_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
              "kernel": platform.release(), "architecture": platform.machine(),
              "cpu": cpu, "memory": memory, "hardware": collect(),
              "commands": [command(cmd) for cmd in (["lspci", "--version"], ["lspci", "-Dnnk"],
                           ["lsusb", "--version"], ["lsusb"], ["lsusb", "-t"])],
              "limitations": "Missing/null fields are unknown, not absent hardware. No Windows support inference."}
    payload = (json.dumps(report, indent=2, sort_keys=True) + "\n").encode()
    (args.output / "inventory.json").write_bytes(payload)
    (args.output / "SHA256SUMS").write_text(hashlib.sha256(payload).hexdigest() + "  inventory.json\n")
    print("Inventory written. Review inventory.json for private information before sharing.")


if __name__ == "__main__":
    main()
