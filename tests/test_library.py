import json
from pathlib import Path
import struct
import tempfile
import unittest

from clauxos.library import Game, launch_command, load_games


class LibraryTest(unittest.TestCase):
    def test_native_and_steam_entries(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "games.json"
            native = str(Path(directory) / "native-game")
            path.write_text(json.dumps([
                {"title": "Local", "executable": native, "args": ["with spaces"]},
                {"title": "Steam", "runner": "steam", "appid": "10"},
            ]))
            entries = load_games(path)
            self.assertEqual(launch_command(entries["Local"], path.parent, "Player", "Local"),
                             (native, ["with spaces"], {}))
            self.assertEqual(
                launch_command(entries["Steam"], path.parent, "Player", "Steam",
                               resolve=lambda name: "/usr/bin/" + name),
                ("/usr/bin/steam", ["-applaunch", "10"], {}),
            )

    @unittest.skipUnless(struct.calcsize("P") == 8, "UMU requires amd64")
    def test_umu_isolates_prefixes(self):
        game = Game("umu", "/games/test.exe", ("one argument",), "gog", "GE-Proton")
        base = Path("/data")
        resolve = lambda _: "/usr/bin/umu-run"
        program, args, env = launch_command(game, base, "Player", "A", resolve=resolve)
        self.assertEqual((program, args), ("/usr/bin/umu-run", ["/games/test.exe", "one argument"]))
        self.assertEqual((env["STORE"], env["PROTONPATH"]), ("gog", "GE-Proton"))
        for account, title in (("Guest", "A"), ("Player", "B")):
            other_env = launch_command(game, base, account, title, resolve=resolve)[2]
            self.assertNotEqual(env["WINEPREFIX"], other_env["WINEPREFIX"])
        self.assertEqual(Path(env["WINEPREFIX"]).parent, base / "prefixes")
