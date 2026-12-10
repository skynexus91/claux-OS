"""Launch a compiled Windows fixture through ClauxOS using an installed UMU runner."""
import os
from pathlib import Path
import sys

from clauxos.launcher import Launcher, QGuiApplication, QProcess


def main():
    directory = Path(sys.argv[1]).resolve()
    os.environ["XDG_CONFIG_HOME"] = str(directory)
    app = QGuiApplication([])
    launcher = Launcher()
    launcher.data_path = directory / "data"
    if not launcher.add_game("Windows smoke test", "umu", str(directory / "claux-test.exe"), ""):
        raise RuntimeError("Could not register the Windows test executable")
    launcher.launch_game("Windows smoke test")
    if not launcher.game.waitForStarted(10000) or not launcher.game.waitForFinished(600000):
        raise RuntimeError(launcher.game.errorString())
    output = bytes(launcher.game.readAllStandardOutput())
    stderr = bytes(launcher.game.readAllStandardError())
    sys.stderr.write(stderr.decode(errors="replace"))
    marker = directory / "claux-smoke-result.txt"
    if (launcher.game.exitStatus() != QProcess.ExitStatus.NormalExit
            or launcher.game.exitCode() != 0
            or not marker.is_file()
            or marker.read_text().strip() != "CLAUX_WINDOWS_SMOKE_OK"):
        raise RuntimeError(f"Unexpected Windows test output: exit={launcher.game.exitCode()}, {output!r}")
    prefixes = list((launcher.data_path / "prefixes").iterdir())
    if len(prefixes) != 1 or not any((prefixes[0] / folder).is_dir()
                                     for folder in ("drive_c", "pfx/drive_c")):
        raise RuntimeError("UMU did not create the configured prefix")
    print("CLAUX_WINDOWS_SMOKE_OK")
    app.quit()


if __name__ == "__main__":
    main()
