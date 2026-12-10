import json
import os
from pathlib import Path
import shutil
import sys

try:
    from PySide6.QtCore import QObject, QProcess, QProcessEnvironment, Property, QTimer, QUrl, Signal, Slot
    from PySide6.QtGui import QDesktopServices, QGuiApplication
    from PySide6.QtQml import QQmlApplicationEngine
except ModuleNotFoundError as error:
    if error.name != "PySide6":
        raise
    from PyQt6.QtCore import QObject, QProcess, QProcessEnvironment, QTimer, QUrl
    from PyQt6.QtCore import pyqtProperty as Property, pyqtSignal as Signal, pyqtSlot as Slot
    from PyQt6.QtGui import QDesktopServices, QGuiApplication
    from PyQt6.QtQml import QQmlApplicationEngine

from .core import (
    bios_digest, cpu_topology, diagnostic, effective_mode, fps_options, hardware_tier,
    import_bios, read, save_json, scope_properties,
)
from .graphics import ANR_OPTIONS, GRAPHICS_OPTIONS, anr_override, graphics_plan, run_probe, supported_anr_gpu
from .library import controller_role, launch_command, load_games, parse_games


MODES = ("Auto", "Eco", "Balanced", "Performance", "Maximum FPS")

FLATPAKS = {
    "Steam": "com.valvesoftware.Steam",
    "Heroic": "com.heroicgameslauncher.hgl",
    "Lutris": "net.lutris.Lutris",
    "Discord": "com.discordapp.Discord",
    "PCSX2": "net.pcsx2.PCSX2",
    "PPSSPP": "org.ppsspp.PPSSPP",
    "Dolphin": "org.DolphinEmu.dolphin-emu",
}

APPS = {
    "Steam": ("steam", ["-gamepadui"], "https://store.steampowered.com/about/"),
    "Heroic": ("heroic", [], "https://heroicgameslauncher.com/"),
    "Lutris": ("lutris", [], "https://lutris.net/downloads"),
    "RetroArch": ("retroarch", [], "https://www.retroarch.com/"),
    "PCSX-R": ("pcsxr", [], "https://packages.debian.org/pcsxr"),
    "DuckStation": ("duckstation-qt", [], "https://www.duckstation.org/"),
    "RPCS3": ("rpcs3", [], "https://github.com/RPCS3/rpcs3"),
    "Vita3K": ("Vita3K", [], "https://vita3k.org/"),
    "Dolphin": ("dolphin-emu", [], "https://dolphin-emu.org/download/"),
    "DOSBox": ("dosbox", [], "https://www.dosbox.com/"),
    "MAME": ("/usr/games/mame", [], "https://www.mamedev.org/"),
    "Stella": ("stella", [], "https://stella-emu.github.io/"),
    "PCSX2": ("pcsx2", [], "https://pcsx2.net/"),
    "PPSSPP": ("PPSSPPSDL", [], "https://www.ppsspp.org/"),
    "ANR Setup": (None, [], "https://github.com/apex-compute/ANR#anr-fg-beta"),
    "PS Plus": (None, [], "https://www.playstation.com/en-us/support/subscriptions/"),
    "PS Remote Play": (None, [], "https://www.playstation.com/en-us/support/games/playstation-remote-play-on-pc-and-mac/"),
    "PS Account": (None, [], "https://www.playstation.com/en-us/support/account/"),
    "Discord": ("discord", [], "https://discord.com/app"),
    "Facebook": (None, [], "https://www.facebook.com/"),
    "X": (None, [], "https://x.com/"),
    "Bluetooth": ("blueman-manager", [], None),
    "Installer": ("calamares-install-debian", [], None),
}


class Launcher(QObject):
    changed = Signal()
    report_ready = Signal(str)
    input_action = Signal(str)
    suspend_rendering = Signal(bool)

    def __init__(self):
        super().__init__()
        config = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
        data = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
        self.data_path = data / "clauxos"
        self.state_path = config / "clauxos" / "launcher.json"
        system_language = os.environ.get("LANG", "").partition("_")[0].lower()
        initial_locale = "ro" if system_language == "ro" else "en"
        self.state = {"locale": initial_locale, "current": "Player", "profiles": {"Player": "Auto"}}
        if self.state_path.exists():
            self.state.update(json.loads(self.state_path.read_text(encoding="utf-8")))
        sold_model = read("/etc/clauxos/model")
        self.sold_model = sold_model if sold_model in ("Claux X", "Claux X Pro", "Claux X Pro X") else ""
        self.tier = self.sold_model or hardware_tier(*cpu_topology())
        self.pending_bios = None
        self.game = QProcess(self)
        self.using_gamescope = False
        self.pending_title = None
        self.game.started.connect(self.record_launch)
        self.game.finished.connect(self.game_finished)
        self.game.errorOccurred.connect(self.game_error)

    @Property(bool, notify=changed)
    def reduce_motion(self):
        return bool(self.state.get("reduce_motion", False))

    @Slot()
    def toggle_motion(self):
        self.state["reduce_motion"] = not self.reduce_motion
        self.commit()

    @Property(str, notify=changed)
    def locale(self):
        return self.state["locale"]

    @Property(str, notify=changed)
    def account(self):
        return self.state["current"]

    @Property("QStringList", notify=changed)
    def accounts(self):
        return list(self.state["profiles"])

    @Property(str, notify=changed)
    def mode(self):
        return self.state["profiles"][self.account]

    @Property(str, constant=True)
    def model(self):
        return self.sold_model

    @Property(str, constant=True)
    def tier_name(self):
        return self.tier

    def commit(self):
        save_json(self.state_path, self.state)
        self.changed.emit()

    @Slot(str)
    def set_locale(self, locale):
        if locale in ("ro", "en"):
            self.state["locale"] = locale
            self.commit()

    @Slot(str)
    def set_mode(self, mode):
        if mode in MODES:
            self.state["profiles"][self.account] = mode
            self.commit()

    @Slot(str)
    def switch_to(self, name):
        if name in self.state["profiles"]:
            self.state["current"] = name
            self.commit()

    @Slot(str)
    def add_account(self, name):
        name = name.strip()
        if 1 <= len(name) <= 48 and name not in self.state["profiles"]:
            self.state["profiles"][name] = "Auto"
            self.switch_to(name)

    @Slot(str)
    def remove_account(self, name):
        if name != self.account and name in self.state["profiles"]:
            del self.state["profiles"][name]
            self.state.get("settings", {}).pop(name, None)
            self.commit()

    def profile_settings(self):
        return self.state.get("settings", {}).get(self.account, {})

    def game_library(self):
        system = load_games(Path("/usr/share/clauxos/games.json"))
        local = load_games(self.state_path.with_name("games.json"))
        return system | local

    @Property("QStringList", notify=changed)
    def games(self):
        try:
            return list(self.game_library())
        except (OSError, ValueError, KeyError, TypeError):
            return []

    @Property("QStringList", notify=changed)
    def recent_games(self):
        games = self.games
        return [title for title in self.profile_settings().get("recent", []) if title in games][:4]

    def record_launch(self):
        if self.pending_title is None:
            return
        profile = self.state.setdefault("settings", {}).setdefault(self.account, {})
        recent = [title for title in profile.get("recent", []) if title != self.pending_title]
        profile["recent"] = [self.pending_title, *recent][:10]
        self.pending_title = None
        self.commit()

    @Slot(str, result=QUrl)
    def artwork(self, title):
        artwork = self.state.get("artwork", {}).get(title)
        if artwork:
            path = Path(artwork).expanduser()
            if path.is_absolute() and path.is_file():
                return QUrl.fromLocalFile(str(path))
        return QUrl()

    @Slot(str, str)
    def set_game_art(self, title, source):
        path = Path(source.strip()).expanduser()
        if (title in self.games and path.is_absolute() and path.is_file()
                and path.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp")):
            self.state.setdefault("artwork", {})[title] = str(path)
            self.commit()

    @Slot(str, str, str, str, result=bool)
    def add_game(self, title, runner, target, store):
        library = self.state_path.with_name("games.json")
        entry = {"title": title.strip(), "runner": runner}
        if runner == "steam":
            entry["appid"] = target.strip()
        else:
            entry["executable"] = target.strip()
        if runner == "umu" and store.strip():
            entry["store"] = store.strip()
        try:
            entries = json.loads(library.read_text(encoding="utf-8")) if library.exists() else []
            parse_games(entries)
            entries.append(entry)
            parse_games(entries)
            save_json(library, entries)
        except (OSError, ValueError, KeyError, TypeError) as error:
            self.report_ready.emit(str(error))
            return False
        self.changed.emit()
        return True

    @Property("QVariantList", constant=True)
    def frame_caps(self):
        return fps_options(self.tier)

    @Slot(str, result="QVariantMap")
    def game_profile(self, title):
        return self.profile_settings().get("games", {}).get(title, {})

    @Slot(str, str, int)
    def set_game_profile(self, title, mode, fps):
        if title not in self.games or mode not in MODES or fps not in [-1, *self.frame_caps]:
            return
        profile = self.state.setdefault("settings", {}).setdefault(self.account, {})
        settings = profile.setdefault("games", {}).setdefault(title, {})
        settings["mode"] = mode
        settings["fps"] = None if fps == -1 else fps
        self.commit()

    @Slot(str, str, str)
    def set_game_graphics(self, title, graphics, anr):
        if title not in self.games or graphics not in GRAPHICS_OPTIONS or anr not in ANR_OPTIONS:
            return
        profile = self.state.setdefault("settings", {}).setdefault(self.account, {})
        settings = profile.setdefault("games", {}).setdefault(title, {})
        settings.update(graphics=graphics, anr=anr)
        self.commit()

    @Slot(str)
    def launch_game(self, title):
        try:
            game = self.game_library()[title]
            executable, args, environment = launch_command(game, self.data_path, self.account, title)
        except (KeyError, OSError, RuntimeError, ValueError) as error:
            self.report_ready.emit(str(error))
            return
        self.launch(executable, args, title, environment,
                    cwd=Path(game.target).parent if game.runner != "steam" else None, game=game)

    @Slot(str, str, result=str)
    def inspect_bios(self, source, manifest_path):
        self.pending_bios = None
        try:
            path = Path(source).expanduser()
            if not path.is_file():
                raise ValueError("Select a regular BIOS file")
            manifest = json.loads(Path(manifest_path).expanduser().read_text(encoding="utf-8"))
            if not isinstance(manifest, dict):
                raise ValueError("The BIOS manifest must map SHA-256 digests to filenames")
            digest = bios_digest(path)
            if digest not in manifest:
                raise ValueError(f"Unknown BIOS SHA-256: {digest}")
            self.pending_bios = (path, digest, manifest)
            return digest
        except (OSError, ValueError) as error:
            self.report_ready.emit(str(error))
            return ""

    @Slot()
    def confirm_bios(self):
        if self.pending_bios is None:
            return
        path, digest, manifest = self.pending_bios
        self.pending_bios = None
        try:
            installed = import_bios(path, self.data_path / "bios", digest, manifest, confirmed=True)
            self.report_ready.emit(str(installed))
        except (OSError, ValueError, TypeError) as error:
            self.report_ready.emit(str(error))

    @Slot()
    def report(self):
        self.report_ready.emit(json.dumps(diagnostic(), indent=2))

    def game_finished(self, exit_code, _status):
        self.suspend_rendering.emit(False)
        if self.using_gamescope and exit_code:
            self.report_ready.emit(
                "Gamescope s-a închis cu eroare. Poți relansa jocul cu setarea grafică implicită."
                if self.locale == "ro" else "Gamescope exited with an error. Retry with Game default graphics."
            )
        self.using_gamescope = False

    def game_error(self, _error):
        self.pending_title = None
        self.suspend_rendering.emit(False)
        self.report_ready.emit(self.game.errorString())

    @Slot(str)
    def open(self, name):
        program, args, url = APPS[name]
        executable = shutil.which(program) if program else None
        if not executable and name in FLATPAKS:
            flatpak = shutil.which("flatpak")
            if flatpak:
                import subprocess
                installed = subprocess.run([flatpak, "info", FLATPAKS[name]],
                                           capture_output=True, check=False)
                if installed.returncode == 0:
                    executable, args = flatpak, ["run", FLATPAKS[name], *args]
        if not executable:
            if url:
                QDesktopServices.openUrl(QUrl(url))
            else:
                self.report_ready.emit(f"{name}: application unavailable")
            return
        if name in ("Discord", "Bluetooth", "Installer"):
            QProcess.startDetached(executable, args)
            return
        self.launch(executable, args)

    def launch(self, executable, args, title=None, overrides=None, *, cwd=None, game=None):
        if self.game.state() != QProcess.ProcessState.NotRunning:
            self.report_ready.emit("A gaming client is already running")
            return
        status = diagnostic()
        game_settings = self.profile_settings().get("games", {}).get(title, {})
        mode = effective_mode(game_settings.get("mode"), self.mode, on_battery=status["battery"],
                              hot=(status["temperature_c"] or 0) >= 85)
        fps = game_settings.get("fps")
        fps = fps if fps in fps_options(self.tier) else None
        overlay = shutil.which("mangohud")
        opt_in_fsr = game_settings.get("graphics") == "gamescope-fsr1" and shutil.which("gamescope")
        graphics_probe = run_probe("vulkaninfo", "--summary") if opt_in_fsr else ""
        gamescope_help = run_probe("gamescope", "--help") if graphics_probe else ""
        screen = QGuiApplication.primaryScreen()
        size = (screen.size().width(), screen.size().height()) if screen else (1280, 720)
        executable, args, wrapped, notice = graphics_plan(
            game, game_settings, executable, args, size, fps,
            direct_display=bool(os.environ.get("WAYLAND_DISPLAY") or os.environ.get("DISPLAY")),
            vulkan_summary=graphics_probe, gamescope_help=gamescope_help,
        )
        if notice:
            self.report_ready.emit(
                "Gamescope FSR 1 indisponibil. Jocul va porni fără filtrul FSR."
                if self.locale == "ro" else "Gamescope FSR 1 unavailable. Starting without the FSR filter."
            )
        environment = QProcessEnvironment.systemEnvironment()
        for key, value in (overrides or {}).items():
            environment.insert(key, value)
        gpu = game_settings.get("mesa_gpu")
        if type(gpu) is int and 0 <= gpu <= 8:
            environment.insert("DRI_PRIME", str(gpu))
        anr = game_settings.get("anr", "off")
        if anr != "off":
            valve = read("/sys/class/dmi/id/sys_vendor").lower() == "valve"
            eligible = supported_anr_gpu(run_probe("lspci", "-Dnn"), valve)
            override, anr_notice = anr_override(anr, game, eligible, environment.value("WINEDLLOVERRIDES"))
            if anr_notice:
                self.report_ready.emit(
                    "ANR FG beta nu a fost aplicat. Verifică GPU-ul, runtime-ul și instalarea oficială."
                    if self.locale == "ro" else "ANR FG beta was skipped. Check the GPU, runner and official setup."
                )
            elif override:
                environment.insert("WINEDLLOVERRIDES", override)
        if fps and overlay and not wrapped and (game is None or game.runner != "steam"):
            environment.insert("MANGOHUD_CONFIG", f"fps_limit={fps},no_display")
            executable, args = overlay, [executable, *args]
        self.pending_title = title
        self.using_gamescope = wrapped
        self.game.setWorkingDirectory(str(cwd) if cwd is not None else "")
        self.game.setProcessEnvironment(environment)
        properties = scope_properties(mode, game_settings.get("memory_high_mib"))
        scope = shutil.which("systemd-run")
        if (properties and scope and status["cgroup_v2"]
                and os.environ.get("DBUS_SESSION_BUS_ADDRESS")):
            options = [argument for prop in properties for argument in ("-p", prop)]
            self.game.start(scope, ["--user", "--scope", "--quiet", *options,
                                    "--", executable, *args])
        else:
            self.game.start(executable, args)
        if mode == "Maximum FPS":
            self.suspend_rendering.emit(True)


def start_controller(launcher):
    import pygame

    pygame.display.init()
    pygame.joystick.init()
    devices = {}
    timer = QTimer(launcher)

    def poll():
        for event in pygame.event.get():
            if event.type == pygame.JOYDEVICEADDED:
                device = pygame.joystick.Joystick(event.device_index)
                devices[device.get_instance_id()] = device
            elif event.type == pygame.JOYDEVICEREMOVED:
                devices.pop(event.instance_id, None)
            elif event.type in (pygame.JOYHATMOTION, pygame.JOYBUTTONDOWN):
                device = devices.get(event.instance_id)
                if device is None:
                    continue
                player, buttons = controller_role(
                    device.get_guid(), launcher.profile_settings().get("controllers", {}))
                if player != 1:
                    continue
                if event.type == pygame.JOYHATMOTION:
                    x, y = event.value
                    action = "right" if x > 0 else "left" if x < 0 else "up" if y > 0 else "down" if y < 0 else ""
                else:
                    action = buttons.get(str(event.button))
                if action in ("left", "right", "up", "down", "next", "previous", "select", "back", "social", "add", "options"):
                    launcher.input_action.emit(action)

    timer.timeout.connect(poll)
    timer.start(20)


def main():
    smoke = "--smoke-test" in sys.argv
    app = QGuiApplication([sys.argv[0]])
    launcher = Launcher()
    engine = QQmlApplicationEngine()
    engine.rootContext().setContextProperty("claux", launcher)
    engine.load(QUrl.fromLocalFile(str(Path(__file__).with_name("Main.qml"))))
    if not engine.rootObjects():
        return 1
    if smoke:
        QTimer.singleShot(200, app.quit)
    else:
        start_controller(launcher)
    status = app.exec()
    del engine
    return status


if __name__ == "__main__":
    sys.exit(main())
