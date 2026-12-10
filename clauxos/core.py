import hashlib
import json
import os
from pathlib import Path
import tempfile


def hardware_tier(cores, threads):
    if cores >= 6:
        return "Claux X Pro X"
    if (cores, threads) > (4, 8):
        return "Claux X Pro"
    return "Claux X"


def fps_options(tier):
    standard = [30, 40, 45, 50, 60]
    return standard + [90, 120, 144, 0] if tier == "Claux X Pro X" else standard


def effective_mode(manual_game, manual_account, *, on_battery, hot):
    for mode in (manual_game, manual_account):
        if mode and mode != "Auto":
            return mode
    return "Eco" if on_battery or hot else "Balanced"


def scope_properties(mode, memory_high):
    weights = {
        "Eco": ("CPUWeight=50", "IOWeight=50"),
        "Performance": ("CPUWeight=200", "IOWeight=150"),
        "Maximum FPS": ("CPUWeight=400", "IOWeight=200"),
    }
    properties = list(weights.get(mode, ()))
    if type(memory_high) is int and 256 <= memory_high <= 1024 * 1024:
        properties.append(f"MemoryHigh={memory_high}M")
    return properties


def read(path, fallback=""):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return fallback


def cpu_topology():
    cores = set()
    threads = 0
    for topology in Path("/sys/devices/system/cpu").glob("cpu[0-9]*/topology"):
        if read(topology.parent / "online", "1") != "1":
            continue
        package = read(topology / "physical_package_id")
        core = read(topology / "core_id")
        if package and core:
            cores.add((package, core))
        threads += 1
    return len(cores) or threads or os.cpu_count() or 1, threads or os.cpu_count() or 1


def diagnostic():
    temperatures = [
        int(value) / 1000 for path in Path("/sys/class/thermal").glob("thermal_zone*/temp")
        if (value := read(path)).lstrip("-").isdigit() and 0 < int(value) < 150000
    ]
    battery = any(read(path) == "Discharging"
                  for path in Path("/sys/class/power_supply").glob("*/status"))
    power = [int(value) / 1000000
             for path in Path("/sys/class/power_supply").glob("*/power_now")
             if (value := read(path)).isdigit()]
    return {
        "temperature_c": max(temperatures, default=None),
        "battery": battery,
        "battery_power_w": sum(power) if battery and power else None,
        "memory_pressure": read("/proc/pressure/memory") or None,
        "memory_available": next((line.split(":", 1)[1].strip()
                                  for line in read("/proc/meminfo").splitlines()
                                  if line.startswith("MemAvailable:")), None),
        "zram_devices": sorted(path.name for path in Path("/sys/block").glob("zram*")),
        "cgroup_v2": Path("/sys/fs/cgroup/cgroup.controllers").is_file(),
        "gpu_drivers": sorted({path.resolve().name for path in
                               Path("/sys/class/drm").glob("card[0-9]/device/driver")}),
    }


def save_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                     delete=False) as temporary:
        temp = Path(temporary.name)
        try:
            json.dump(value, temporary, ensure_ascii=False, indent=2)
            temporary.close()
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def bios_digest(path):
    with Path(path).open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def import_bios(source, directory, digest, manifest, *, confirmed=False):
    if not confirmed:
        raise ValueError("Confirmation required")
    name = manifest.get(digest)
    if not name or Path(name).name != name or name in (".", "..") or "\\" in name:
        raise ValueError("Unknown BIOS SHA-256")
    directory.mkdir(parents=True, exist_ok=True)
    destination = directory / name
    with tempfile.NamedTemporaryFile(dir=directory, delete=False) as staging:
        staged = Path(staging.name)
        try:
            actual = hashlib.sha256()
            with Path(source).open("rb") as original:
                while chunk := original.read(1024 * 1024):
                    actual.update(chunk)
                    staging.write(chunk)
            staging.close()
            if actual.hexdigest() != digest:
                raise ValueError("BIOS changed after inspection")
            os.link(staged, destination)
        finally:
            staging.close()
            staged.unlink(missing_ok=True)
    return destination
