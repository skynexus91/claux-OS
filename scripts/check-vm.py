"""Capture a PNG from the VM's QMP socket and optionally send monitor commands."""
import argparse
import json
from pathlib import Path
import socket
import struct
import tempfile
import time
import zlib


def png_chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def ppm_as_png(ppm):
    magic, size, maximum, rgb = ppm.split(b"\n", 3)
    if magic != b"P6" or maximum != b"255":
        raise ValueError("Unexpected QEMU screendump format")
    width, height = map(int, size.split())
    stride = width * 3
    if len(rgb) != height * stride:
        raise ValueError("Incomplete QEMU screendump")
    rows = b"".join(b"\0" + rgb[offset:offset + stride]
                    for offset in range(0, len(rgb), stride))
    return (b"\x89PNG\r\n\x1a\n" +
            png_chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)) +
            png_chunk(b"IDAT", zlib.compress(rows)) + png_chunk(b"IEND", b""))


def qmp_command(stream, command, **arguments):
    stream.write(json.dumps({"execute": command, "arguments": arguments}).encode() + b"\n")
    while line := stream.readline():
        response = json.loads(line)
        if "error" in response:
            raise RuntimeError(response["error"])
        if "return" in response:
            return response["return"]
    raise EOFError("QMP disconnected")


def screen_ppm(stream):
    with tempfile.TemporaryDirectory() as temporary:
        ppm = Path(temporary) / "screen.ppm"
        qmp_command(stream, "screendump", filename=str(ppm))
        return ppm.read_bytes()


def click(stream, x, y):
    width, height = map(int, screen_ppm(stream).split(b"\n", 2)[1].split())
    if not (0 <= x < width and 0 <= y < height):
        raise ValueError("Click outside VM screen")
    qmp_command(stream, "input-send-event", events=[
        {"type": "abs", "data": {"axis": "x", "value": round(x * 32767 / width)}},
        {"type": "abs", "data": {"axis": "y", "value": round(y * 32767 / height)}},
        {"type": "btn", "data": {"button": "left", "down": True}},
    ])
    time.sleep(0.1)
    qmp_command(stream, "input-send-event", events=[
        {"type": "btn", "data": {"button": "left", "down": False}},
    ])


def type_text(stream, value):
    punctuation = {" ": "spc", ".": "dot", "/": "slash", "-": "minus",
                   "_": "shift-minus", ":": "shift-semicolon", "=": "equal",
                   ";": "semicolon", "@": "shift-2"}
    for character in value:
        if character in punctuation:
            key = punctuation[character]
        elif character.isascii() and character.isalnum():
            key = "shift-" + character.lower() if character.isupper() else character
        else:
            raise ValueError(f"Unsupported monitor keyboard character: {character!r}")
        qmp_command(stream, "human-monitor-command", **{"command-line": f"sendkey {key} 35"})
        time.sleep(0.06)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("socket", type=Path)
    parser.add_argument("--capture", type=Path)
    parser.add_argument("--click", nargs=2, type=int, action="append", default=[])
    parser.add_argument("--type", dest="text")
    parser.add_argument("--enter", action="store_true")
    parser.add_argument("--monitor", action="append", default=[])
    args = parser.parse_args()
    with socket.socket(socket.AF_UNIX) as connection:
        connection.settimeout(15)
        connection.connect(str(args.socket))
        with connection.makefile("rwb", buffering=0) as stream:
            json.loads(stream.readline())
            qmp_command(stream, "qmp_capabilities")
            for command in args.monitor:
                print(qmp_command(stream, "human-monitor-command", **{"command-line": command}))
            for x, y in args.click:
                click(stream, x, y)
            if args.text is not None:
                type_text(stream, args.text)
            if args.enter:
                qmp_command(stream, "human-monitor-command", **{"command-line": "sendkey ret"})
            if args.capture:
                args.capture.write_bytes(ppm_as_png(screen_ppm(stream)))


if __name__ == "__main__":
    main()
