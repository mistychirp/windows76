#!/usr/bin/env python3
"""Synthetic-only tests: do not inventory the executing machine."""
import importlib.util
import pathlib
import subprocess
import sys
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("inventory", pathlib.Path(__file__).with_name("hardware-inventory.py"))
inventory = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inventory)


class InventoryTests(unittest.TestCase):
    def test_allowlist_and_unknowns(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            values = {
                "bus/pci/devices/0000:01:00.0/vendor": "0x1002",
                "bus/pci/devices/0000:01:00.0/device": "0x731f",
                "bus/pci/devices/0000:01:00.0/subsystem_device": "0x0001",
                "bus/usb/devices/1-1/idVendor": "1234",
                "bus/usb/devices/1-1/idProduct": "5678",
                "bus/usb/devices/1-1/serial": "SECRET_USB",
                "class/dmi/id/product_name": "Synthetic board",
                "class/dmi/id/product_serial": "SECRET_DMI",
                "class/block/sda/device/model": "Synthetic disk",
                "class/block/sda/device/serial": "SECRET_DISK",
                "class/block/sda/size": "2048",
                "class/block/sda1/partition": "1",
                "class/drm/card0-HDMI-A-1/status": "connected",
                "class/drm/card0-HDMI-A-1/edid": "SECRET_EDID",
                "bus/acpi/devices/PNP0C09:00/hid": "PNP0C09",
            }
            for name, value in values.items():
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(value)
            report = inventory.collect(root)
            self.assertEqual(report["pci"][0]["vendor"], "0x1002")
            self.assertIsNone(report["pci"][0]["revision"])
            self.assertEqual(report["usb"][0]["idProduct"], "5678")
            self.assertEqual(len(report["storage"]), 1)
            self.assertEqual(report["acpi"][0]["hid"], "PNP0C09")
            self.assertNotIn("SECRET", str(report))
            self.assertFalse(report["current_boot_uefi"])

    def test_missing_command(self):
        self.assertEqual(inventory.command(["windows76-nonexistent-inventory-command"])["status"], "BLOCKED")

    def test_existing_directory_refused_before_inventory(self):
        with tempfile.TemporaryDirectory() as tmp:
            marker = pathlib.Path(tmp) / "preserve.txt"
            marker.write_text("unchanged")
            run = subprocess.run([sys.executable, "-I", str(pathlib.Path(inventory.__file__)),
                                  "desktop", tmp], capture_output=True, text=True, check=False)
            self.assertEqual(run.returncode, 2)
            self.assertEqual(marker.read_text(), "unchanged")
            self.assertEqual(list(pathlib.Path(tmp).iterdir()), [marker])

    def test_empty_sysfs(self):
        with tempfile.TemporaryDirectory() as tmp:
            report = inventory.collect(pathlib.Path(tmp))
            self.assertEqual(report["pci"], [])
            self.assertIsNone(report["dmi"]["board_name"])


if __name__ == "__main__":
    unittest.main()
