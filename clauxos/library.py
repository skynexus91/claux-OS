"""Read local games and controller preferences that belong to a launcher profile."""
from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import shutil
import struct


@dataclass(frozen=True)
class Game:
    runner: str
    target: str
    args: tuple[str, ...]
    store: str
    proton: str


def load_games(path):
    if not path.exists():
        return {}
    return parse_games(json.loads(path.read_text(encoding="utf-8")))


def parse_games(raw):
    if not isinstance(raw, list):
        raise ValueError("The game library must contain an array")
    games = {}
    for entry in raw:
        title = entry["title"]
        runner = entry.get("runner", "native")
        target = entry.get("appid") if runner == "steam" else entry.get("executable")
        args = entry.get("args", [])
        store = entry.get("store", "")
        proton = entry.get("proton", "")
        if (not isinstance(title, str) or not title.strip() or title in games
                or not isinstance(target, str) or not isinstance(args, list)
                or not all(isinstance(arg, str) for arg in args)
                or not isinstance(store, str) or not isinstance(proton, str)):
            raise ValueError("Invalid local game entry")
        if runner == "steam":
            if not (target.isascii() and target.isdecimal() and 0 < int(target) < 2**32) or args:
                raise ValueError("Steam requires a numeric AppID")
        elif runner in ("native", "umu"):
            target = str(Path(target).expanduser())
            if not Path(target).is_absolute():
                raise ValueError("An absolute executable path is required")
        else:
            raise ValueError("Unknown game runner")
        games[title] = Game(runner, target, tuple(args), store, proton)
    return games


def launch_command(game, data_dir, account, title, *, resolve=shutil.which):
    if game.runner == "native":
        return game.target, list(game.args), {}
    if game.runner == "steam":
        steam = resolve("steam")
        if steam:
            return steam, ["-applaunch", game.target], {}
        flatpak = resolve("flatpak")
        if flatpak:
            return flatpak, ["run", "com.valvesoftware.Steam", "-applaunch", game.target], {}
        raise RuntimeError("Install Steam before launching this game")
    if struct.calcsize("P") != 8:
        raise RuntimeError("UMU-Proton requires the amd64 ClauxOS image")
    umu = resolve("umu-run")
    if not umu:
        raise RuntimeError("Install umu-launcher before launching this Windows game")
    key = hashlib.sha256(json.dumps([account, title]).encode()).hexdigest()[:32]
    environment = {"WINEPREFIX": str(data_dir / "prefixes" / key)}
    if game.store:
        environment["STORE"] = game.store
    if game.proton:
        environment["PROTONPATH"] = game.proton
    return umu, [game.target, *game.args], environment


def controller_role(guid, preferences):
    config = preferences.get(guid, {})
    return config.get("player", 1), config.get("buttons", {
        "0": "select", "1": "back", "2": "add", "3": "options", "7": "social",
        "11": "up", "12": "down", "13": "left", "14": "right",
    })
