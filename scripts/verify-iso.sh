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
menu_dir=$(mktemp -d)
trap 'rm -rf -- "$menu_dir"' EXIT
xorriso -osirrox on -indev "$iso" -extract /isolinux/live.cfg "$menu_dir/syslinux.cfg"
for menu in "$menu_dir/syslinux.cfg"; do
    grep -F 'ClauxOS Live - English' "$menu"
    grep -F 'ClauxOS Live - Romana' "$menu"
    grep -F 'locales=en_US.UTF-8,ro_RO.UTF-8' "$menu"
    grep -F 'locales=ro_RO.UTF-8,en_US.UTF-8' "$menu"
done
if [[ "$name" == *amd64* ]]; then
    xorriso -osirrox on -indev "$iso" -extract /boot/grub/grub.cfg "$menu_dir/grub.cfg"
    grep -F 'ClauxOS Live - English' "$menu_dir/grub.cfg"
    grep -F 'ClauxOS Live - Romana' "$menu_dir/grub.cfg"
    grep -F 'locales=ro_RO.UTF-8,en_US.UTF-8' "$menu_dir/grub.cfg"
fi
if [[ -n "${CLAUX_SOURCE_REVISION:-}" ]]; then
    test "$(read_live etc/clauxos/source-revision)" = "$CLAUX_SOURCE_REVISION"
fi
if [[ "$name" == *amd64* ]]; then
    xorriso -osirrox on -indev "$iso" -extract /live/filesystem.packages "$menu_dir/packages"
    awk '{print $1}' "$menu_dir/packages" > "$menu_dir/package-names"
    while IFS= read -r package; do
        [[ -z "$package" ]] || grep -Fxq "$package" "$menu_dir/package-names"
    done < "$src/live/packages.list.chroot"
    if [[ "${CLAUX_EXPECT_BUNDLED_GAMES:-0}" == 1 ]]; then
        read_live usr/share/clauxos/games/SHA256SUMS > "$menu_dir/game-hashes"
        test "$(wc -l < "$menu_dir/game-hashes")" -eq 3
        while read -r hash asset; do
            test "$(read_live "usr/share/clauxos/games/$asset" | sha256sum | cut -d' ' -f1)" = "$hash"
        done < "$menu_dir/game-hashes"
        read_live usr/share/doc/clauxos-games/README
    fi
fi
echo "ClauxOS live files match the source."
