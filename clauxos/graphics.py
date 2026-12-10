"""Plan opt-in graphics wrappers without modifying game installations."""
from pathlib import Path
import re
import shutil
import subprocess


GRAPHICS_OPTIONS = ("default", "gamescope-fsr1", "game-fsr", "game-xess")
ANR_OPTIONS = ("off", "dxgi", "winmm")


def run_probe(*args):
    try:
        completed = subprocess.run(args, capture_output=True, text=True, timeout=5, check=False)
        return completed.stdout + completed.stderr if completed.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def has_render_gpu(vulkan_summary):
    return bool(re.search(r"PHYSICAL_DEVICE_TYPE_(DISCRETE|INTEGRATED)_GPU", vulkan_summary))


def supported_anr_gpu(pci_summary, valve_handheld=False):
    for line in pci_summary.splitlines():
        if not re.search(r"\[03(?:00|02|80)\]", line, re.I):
            continue
        if "[1002:" in line.lower():
            if re.search(r"\bRX\s+[5679]\d{3}\b", line, re.I) or (
                valve_handheld and "[1002:163f]" in line.lower()
            ):
                return True
        if "[10de:" in line.lower() and re.search(r"\b(?:RTX\s+[2345]\d{3}|GTX\s+16\d{2})\b", line, re.I):
            return True
        if "[8086:" in line.lower() and re.search(r"\bArc(?:\s+Pro)?\s+[AB]\d{2,3}M?\b", line, re.I):
            return True
    return False


def gamescope_arguments(executable, args, size, fps, fsr_flags):
    width, height = size
    input_width = max(2, (width * 2 // 3) & ~1)
    input_height = max(2, (height * 2 // 3) & ~1)
    flags = ["-f", "-w", str(input_width), "-h", str(input_height),
             "-W", str(width), "-H", str(height), *fsr_flags]
    if fps:
        flags += ["-r", str(fps)]
    return [*flags, "--", executable, *args]


def anr_override(mode, game, gpu_supported, existing):
    if mode == "off":
        return existing, ""
    if mode not in ANR_OPTIONS or game is None or game.runner != "umu" or not gpu_supported:
        return existing, "anr_unavailable"
    directory = Path(game.target).parent
    anr_directory = directory / "OptiScaler" / "custom" / "Apex Neural Rendering FG"
    if not (directory / (mode + ".dll")).is_file() or not anr_directory.is_dir():
        return existing, "anr_setup"
    if re.search(r"(?:^|[;,])\s*\*?" + mode + r"\s*(?:[,=]|$)", existing, re.I):
        return existing, "anr_existing_override"
    return ";".join(filter(None, (existing, mode + "=n,b"))), ""


def graphics_plan(game, settings, program, args, size, fps, *, direct_display,
                  vulkan_summary="", gamescope_help="", resolve=shutil.which):
    if settings.get("graphics") != "gamescope-fsr1":
        return program, args, False, ""
    gamescope = resolve("gamescope")
    if (game is None or game.runner not in ("native", "umu") or not gamescope
            or not direct_display or not has_render_gpu(vulkan_summary)):
        return program, args, False, "gamescope_unavailable"
    if "--filter" in gamescope_help and "fsr" in gamescope_help.lower():
        fsr_flags = ["-F", "fsr"]
    elif "--fsr-upscaling" in gamescope_help:
        fsr_flags = ["-U"]
    else:
        return program, args, False, "gamescope_unavailable"
    return gamescope, gamescope_arguments(program, args, size, fps, fsr_flags), True, ""
