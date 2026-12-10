#!/usr/bin/env bash
set -euo pipefail

src=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
iso=$(realpath -- "${1:?Pass the ISO path}")
name=$(basename -- "$iso")
(cd -- "$(dirname -- "$iso")"; sha256sum -c "$name.sha256")
boot_report=$(xorriso -indev "$iso" -report_el_torito plain -report_system_area plain)
printf '%s\n' "$boot_report"
grep -Eq 'El Torito boot img[[:space:]]*:[[:space:]]+[0-9]+[[:space:]]+BIOS[[:space:]]' <<< "$boot_report"
if [[ "$name" == *amd64* ]]; then
    grep -Eq 'El Torito boot img[[:space:]]*:[[:space:]]+[0-9]+[[:space:]]+UEFI[[:space:]]' <<< "$boot_report"
fi
extents=$(xorriso -indev "$iso" -find /live/filesystem.squashfs -exec report_lba -- |
    awk -F, '/File data lba:/ {gsub(/ /, "", $2); print $2}')
if [[ ! "$extents" =~ ^[0-9]+$ ]]; then
    echo "Expected a contiguous live filesystem in the ISO." >&2
    exit 1
fi
read_live() {
    unsquashfs -o "$((extents * 2048))" -cat "$iso" "$1"
}
for file in "$src"/clauxos/{*.py,Main.qml}; do
    basename=$(basename -- "$file")
    read_live "opt/clauxos/clauxos/$basename" | cmp - "$file"
done
read_live usr/lib/os-release
read_live etc/xdg/autostart/clauxos.desktop | cmp - "$src/live/clauxos.desktop"
read_live usr/local/bin/clauxos | cmp - "$src/live/clauxos"
echo "ClauxOS live files match the source."
