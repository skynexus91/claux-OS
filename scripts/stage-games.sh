#!/usr/bin/env bash
set -euo pipefail

root=${1:?Pass the image staging root}
downloads=${2:?Pass the directory containing the pinned upstream archives}
share="$root/usr/share/clauxos"
licenses="$root/usr/share/doc/clauxos-games"
mkdir -p "$share/games" "$licenses"
(
    cd -- "$downloads"
    sha256sum -c <<'CHECKSUMS'
a2df24d9c9f72e56c2fdc4c703becc47a5700ad0158da8208247635ebeb3779c  thwaite.nes
11cdf18d8945339e282aa9120f941f3e22af95e861e85f37a0fd729a9948676a  thwaite-source.tar.gz
6268b7e34bcc107296285354d14bfc2e6110a10df86d5d4c962d9a76c807af2f  2048-source.tar.gz
2e4c1dd61f20d5686d1dc6f7484ff7bad1e8140c5b17254b59c846e908f689a2  fceumm-source.tar.gz
c5ec138071079b9cad227d6fb875ad4e58a77f173ed3cd8758c04c0ab166d6e7  tobu-upstream.zip
3b5d4b44a634b664a0285337669dc81b900d4d5844b0b14d54d75e4efa6fd1c8  tobu-source.tar.gz
9ba9550ad48438d0836ddab3da480b3b69ffa0aac7b7878b5a0039e7ab429411  CC-BY-4.0.txt
CHECKSUMS
)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/2048" "$work/thwaite" "$work/fceumm" "$work/tobu"
tar -xzf "$downloads/2048-source.tar.gz" -C "$work/2048" --strip-components=1
tar -xzf "$downloads/thwaite-source.tar.gz" -C "$work/thwaite" --strip-components=1
tar -xzf "$downloads/fceumm-source.tar.gz" -C "$work/fceumm" --strip-components=1
tar -xzf "$downloads/tobu-source.tar.gz" -C "$work/tobu" --strip-components=1
python3 -m zipfile -e "$downloads/tobu-upstream.zip" "$work/tobu-publisher"
make -C "$work/fceumm" -j2 platform=unix GIT_VERSION=fb919fb
make -C "$work/2048" -f Makefile.libretro platform=unix 'GIT_VERSION=" unknown"'
install -m644 "$downloads/thwaite.nes" "$share/games/"
install -m644 "$work/2048/2048_libretro.so" "$share/games/"
install -m644 "$work/fceumm/fceumm_libretro.so" "$share/games/"
install -m644 "$work/tobu-publisher/tobutobugirl/tobu.gb" "$share/games/"
install -m644 "$work/tobu/LICENSE" "$licenses/Tobu-MIT.txt"
install -m644 "$downloads/CC-BY-4.0.txt" "$licenses/"
install -m644 "$downloads/tobu-source.tar.gz" "$licenses/"
install -m644 "$work/thwaite/LICENSE.txt" "$licenses/Thwaite-LICENSE.txt"
install -m644 "$work/thwaite/USAGE.html" "$licenses/Thwaite-USAGE.html"
install -m644 "$work/2048/COPYING" "$licenses/2048-COPYING.txt"
install -m644 "$work/fceumm/Copying" "$licenses/FCEUmm-COPYING.txt"
install -m644 "$downloads/"{thwaite-source,2048-source,fceumm-source}.tar.gz "$licenses/"
cat > "$share/games.json" <<'GAMES'
[
  {
    "title": "Thwaite",
    "executable": "/usr/bin/retroarch",
    "args": ["-L", "/usr/share/clauxos/games/fceumm_libretro.so", "/usr/share/clauxos/games/thwaite.nes"]
  },
  {
    "title": "RetroArch 2048",
    "executable": "/usr/bin/retroarch",
    "args": ["-L", "/usr/share/clauxos/games/2048_libretro.so"]
  },
  {
    "title": "Tobu Tobu Girl",
    "executable": "/usr/bin/retroarch",
    "args": ["-L", "/usr/lib/x86_64-linux-gnu/libretro/mgba_libretro.so", "/usr/share/clauxos/games/tobu.gb"]
  }
]
GAMES
cat > "$licenses/README" <<'NOTICE'
Thwaite v0.04, copyright 2011, 2012, 2018 Damian Yerrick.
License: GPL-3.0-or-later, with additional file notices in the supplied source.
Unmodified upstream ROM and source: https://github.com/pinobatch/thwaite-nes/releases/tag/v0.04

RetroArch 2048, libretro contributors. Built from upstream commit
39333f7b13dc4daea7c151d9c38d22b961246343, using Makefile.libretro.
Upstream license and file-level notices are supplied with its source.
https://github.com/libretro/libretro-2048/tree/39333f7b13dc4daea7c151d9c38d22b961246343

FCEUmm, libretro contributors. GNU GPL version 2 and file-level notices.
https://github.com/libretro/libretro-fceumm/tree/fb919fb6fa881aaa6279b765d480220579e5c606
Tobu Tobu Girl, copyright 2017 Tangram Games; original soundtrack by potato-tan.
Game code under MIT; images, text, sound and music under CC BY 4.0.
The Game Boy ROM is the unmodified publisher download.
https://tangramgames.itch.io/tobutobugirl
https://creativecommons.org/licenses/by/4.0/
NOTICE
(cd "$share/games"; sha256sum thwaite.nes 2048_libretro.so fceumm_libretro.so tobu.gb > SHA256SUMS)