import argparse
import json
from pathlib import Path

from .core import bios_digest, import_bios


def main():
    parser = argparse.ArgumentParser(description="Inspect or import a legally obtained BIOS")
    parser.add_argument("source", type=Path)
    parser.add_argument("--manifest", type=Path, required=True,
                        help="Trusted local JSON mapping SHA-256 digests to filenames")
    parser.add_argument("--destination", type=Path)
    parser.add_argument("--confirm", metavar="SHA256")
    args = parser.parse_args()
    digest = bios_digest(args.source)
    manifest = json.loads(args.manifest.read_text())
    print(digest, manifest.get(digest, "unknown"))
    if args.destination is not None:
        try:
            print(import_bios(args.source, args.destination, digest, manifest,
                              confirmed=args.confirm == digest))
        except (ValueError, OSError) as exc:
            parser.exit(1, str(exc) + "\n")


if __name__ == "__main__":
    main()
