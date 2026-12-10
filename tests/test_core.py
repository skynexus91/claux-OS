import hashlib
from pathlib import Path
import tempfile
import unittest

from clauxos.core import bios_digest, effective_mode, fps_options, hardware_tier, import_bios, save_json


class CoreTest(unittest.TestCase):
    def test_tiers_and_caps(self):
        for topology in ((2, 4), (4, 8)):
            self.assertEqual(hardware_tier(*topology), "Claux X")
        for topology in ((4, 10), (5, 5), (5, 10)):
            self.assertEqual(hardware_tier(*topology), "Claux X Pro")
        self.assertEqual(hardware_tier(6, 6), "Claux X Pro X")
        self.assertEqual(max(fps_options("Claux X Pro")), 60)
        self.assertIn(0, fps_options("Claux X Pro X"))

    def test_manual_priority(self):
        state = dict(on_battery=True, hot=True)
        self.assertEqual(effective_mode("Maximum FPS", "Eco", **state), "Maximum FPS")
        self.assertEqual(effective_mode("Auto", "Performance", **state), "Performance")
        self.assertEqual(effective_mode("Auto", "Auto", **state), "Eco")
        self.assertEqual(effective_mode(None, None, on_battery=False, hot=False), "Balanced")

    def test_bios_confirmation_integrity_and_no_overwrite(self):
        with tempfile.TemporaryDirectory() as root:
            source = Path(root) / "dump"
            directory = Path(root) / "bios"
            source.write_bytes(b"synthetic test data")
            digest = bios_digest(source)
            self.assertEqual(digest, hashlib.sha256(b"synthetic test data").hexdigest())
            manifest = {digest: "test.bin"}
            with self.assertRaises(ValueError):
                import_bios(source, directory, digest, manifest)
            with self.assertRaises(ValueError):
                import_bios(source, directory, digest, {digest: "../test.bin"}, confirmed=True)
            result = import_bios(source, directory, digest, manifest, confirmed=True)
            with self.assertRaises(FileExistsError):
                import_bios(source, directory, digest, manifest, confirmed=True)
            source.write_bytes(b"changed")
            with self.assertRaises(ValueError):
                import_bios(source, directory, digest, manifest, confirmed=True)
            self.assertEqual(result.read_bytes(), b"synthetic test data")
            self.assertEqual(list(directory.iterdir()), [result])

    def test_json_replaces_previous_state(self):
        with tempfile.TemporaryDirectory() as root:
            target = Path(root) / "claux" / "state.json"
            save_json(target, {"locale": "ro"})
            save_json(target, {"locale": "en"})
            self.assertIn('"en"', target.read_text())
            self.assertEqual(list(target.parent.iterdir()), [target])
