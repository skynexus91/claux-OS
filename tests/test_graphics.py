from pathlib import Path
import tempfile
import unittest

from clauxos.graphics import anr_override, graphics_plan, supported_anr_gpu
from clauxos.library import Game


GPU = "deviceType = PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU"


class GraphicsTest(unittest.TestCase):
    def setUp(self):
        self.game = Game("native", "/games/test", (), "", "")
        self.settings = {"graphics": "gamescope-fsr1"}

    def test_gamescope_versions_and_frame_limit(self):
        for help_text, flags in (("--filter fsr", ["-F", "fsr"]), ("--fsr-upscaling", ["-U"])):
            with self.subTest(help_text=help_text):
                program, args, wrapped, notice = graphics_plan(
                    self.game, self.settings, "/game", ["arg"], (1920, 1080), 45,
                    direct_display=True, vulkan_summary=GPU, gamescope_help=help_text,
                    resolve=lambda _: "/usr/bin/gamescope",
                )
                self.assertEqual(program, "/usr/bin/gamescope")
                self.assertEqual(args, ["-f", "-w", "1280", "-h", "720", "-W", "1920",
                                        "-H", "1080", *flags, "-r", "45", "--", "/game", "arg"])
                self.assertTrue(wrapped)
                self.assertEqual(notice, "")

    def test_gamescope_fallback_without_supported_display_or_driver(self):
        for display, gpu in ((False, GPU), (True, "PHYSICAL_DEVICE_TYPE_CPU")):
            program, args, wrapped, notice = graphics_plan(
                self.game, self.settings, "/game", ["arg"], (1920, 1080), 45,
                direct_display=display, vulkan_summary=gpu, gamescope_help="--filter fsr",
                resolve=lambda _: "/usr/bin/gamescope",
            )
            self.assertEqual((program, args, wrapped, notice),
                             ("/game", ["arg"], False, "gamescope_unavailable"))

    def test_game_owned_upscalers_do_not_wrap_commands(self):
        for graphics in ("default", "game-fsr", "game-xess"):
            self.assertEqual(
                graphics_plan(self.game, {"graphics": graphics}, "/game", [], (1920, 1080),
                              None, direct_display=True, vulkan_summary=GPU),
                ("/game", [], False, ""),
            )

    def test_anr_conservative_gpu_detection(self):
        self.assertTrue(supported_anr_gpu("01:00 VGA [0300]: NVIDIA RTX 3060 [10de:2503]"))
        self.assertTrue(supported_anr_gpu("01:00 VGA [0300]: Intel Arc B580 [8086:e20b]"))
        self.assertFalse(supported_anr_gpu("00:02 VGA [0300]: Intel HD Graphics 520 [8086:1916]"))
        self.assertFalse(supported_anr_gpu("01:00 Audio [0403]: NVIDIA RTX 3060 [10de:2503]"))

    def test_anr_requires_umu_supported_gpu_and_existing_installation(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            game = Game("umu", str(directory / "game.exe"), (), "", "")
            for eligible, expected in ((False, "anr_unavailable"), (True, "anr_setup")):
                self.assertEqual(anr_override("dxgi", game, eligible, ""), ("", expected))
            (directory / "dxgi.dll").touch()
            (directory / "OptiScaler/custom/Apex Neural Rendering FG").mkdir(parents=True)
            self.assertEqual(anr_override("dxgi", game, True, "other=b"), ("other=b;dxgi=n,b", ""))
            self.assertEqual(anr_override("dxgi", game, True, "dxgi=b"),
                             ("dxgi=b", "anr_existing_override"))
