"""Exercise an actual native process through the library and Qt launcher."""
import os
import tempfile
from unittest.mock import patch

from clauxos.launcher import Launcher, QGuiApplication, QProcess


def main():
    app = QGuiApplication([])
    with tempfile.TemporaryDirectory() as root:
        os.environ["XDG_CONFIG_HOME"] = root
        os.environ["XDG_DATA_HOME"] = root
        launcher = Launcher()
        launcher.add_account("Test")
        launcher.set_locale("en")
        launcher.set_mode("Balanced")
        if launcher.account != "Test" or launcher.locale != "en":
            raise RuntimeError("Could not switch launcher profile")
        if not launcher.add_game("Native smoke test", "native", "/usr/bin/true", ""):
            raise RuntimeError("Could not add a local game")
        with patch("clauxos.launcher.QDesktopServices.openUrl") as open_url:
            launcher.open("PS Plus")
            launcher.open("PS Remote Play")
            addresses = [call.args[0].toString() for call in open_url.call_args_list]
            if len(addresses) != 2 or "/subscriptions/" not in addresses[0] or "remote-play" not in addresses[1]:
                raise RuntimeError("PlayStation links did not open the correct Sony support pages")
        launcher.set_game_profile("Native smoke test", "Balanced", 45)
        if launcher.game_profile("Native smoke test") != {"mode": "Balanced", "fps": 45}:
            raise RuntimeError("Game profile did not preserve the manual choice")
        launcher.set_game_graphics("Native smoke test", "game-xess", "off")
        if Launcher().game_profile("Native smoke test").get("graphics") != "game-xess":
            raise RuntimeError("Graphics preference did not persist")
        launcher.launch_game("Native smoke test")
        if not launcher.game.waitForFinished(10000):
            raise RuntimeError(launcher.game.errorString())
        if (launcher.game.exitStatus() != QProcess.ExitStatus.NormalExit
                or launcher.game.exitCode() != 0):
            raise RuntimeError("Local game did not produce its expected output")
        if Launcher().recent_games != ["Native smoke test"]:
            raise RuntimeError("The executed game was not placed in the active profile's history")
        launcher.switch_to("Player")
        launcher.remove_account("Test")
        if Launcher().accounts != ["Player"]:
            raise RuntimeError("Launcher profile removal did not persist")
    print("CLAUX_NATIVE_SMOKE_OK")
    app.quit()


if __name__ == "__main__":
    main()
