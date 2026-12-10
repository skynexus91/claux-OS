#!/usr/bin/env bash
set -euo pipefail

source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
build_dir=${1:?Pass a new or previously configured directory on a native Linux filesystem}
output_dir=${2:?Pass an output directory}
architecture=${3:-amd64}
case "$architecture" in
    amd64)
        distribution=trixie
        bootloaders="syslinux grub-efi"
        kernel=amd64
        package_list=packages.list.chroot
        ;;
    i386)
        distribution=bookworm
        bootloaders=syslinux
        kernel=686-pae
        package_list=packages-i386.list.chroot
        ;;
    *) echo "Use amd64 or i386." >&2; exit 1 ;;
esac
if [[ $(id -u) != 0 ]]; then
    echo "Run the ISO builder as root on Debian 13 amd64." >&2
    exit 1
fi
mkdir -p "$build_dir" "$output_dir"
output_dir=$(realpath -- "$output_dir")
cd -- "$build_dir"
if [[ ! -e .claux-build ]]; then
    if [[ -n $(ls -A) ]]; then
        echo "Choose an empty build directory." >&2
        exit 1
    fi
    touch .claux-build
fi

export DEBIAN_FRONTEND=noninteractive
lb config --mode debian --distribution "$distribution" --architectures "$architecture" --linux-flavours "$kernel" \
    --chroot-squashfs-compression-type zstd --chroot-squashfs-compression-level 6 \
    --binary-images iso-hybrid --bootloaders "$bootloaders" \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap https://deb.debian.org/debian \
    --mirror-chroot-security https://security.debian.org/debian-security \
    --mirror-binary https://deb.debian.org/debian \
    --mirror-binary-security https://security.debian.org/debian-security \
    --bootappend-live "boot=live components username=claux hostname=clauxos locales=en_US.UTF-8,ro_RO.UTF-8" \
    --iso-volume "ClauxOS 0.3 Preview" --debian-installer none

root=config/includes.chroot
install -Dm644 "$source_dir/live/$package_list" config/package-lists/claux.list.chroot
install -Dm755 "$source_dir/live/clauxos" "$root/usr/local/bin/clauxos"
install -Dm644 "$source_dir/live/clauxos.desktop" "$root/etc/xdg/autostart/clauxos.desktop"
install -Dm644 "$source_dir/live/clauxos.desktop" "$root/usr/share/applications/clauxos.desktop"
install -d "$root/opt/clauxos/clauxos"
install -m644 "$source_dir"/clauxos/{*.py,Main.qml} "$root/opt/clauxos/clauxos/"
install -Dm755 "$source_dir/live/0900-remove-downloaded-firmware.hook.chroot" \
    config/hooks/live/0900-remove-downloaded-firmware.hook.chroot
install -Dm755 "$source_dir/live/0905-live-languages.hook.binary" \
    config/hooks/live/0905-live-languages.hook.binary
revision=${CLAUX_SOURCE_REVISION:-$(git -C "$source_dir" rev-parse --verify HEAD 2>/dev/null || true)}
if [[ "$revision" =~ ^[0-9a-f]{40}$ ]]; then
    install -d "$root/etc/clauxos"
    printf '%s\n' "$revision" > "$root/etc/clauxos/source-revision"
fi
if [[ "$architecture" == amd64 && -n "${CLAUX_GAME_DOWNLOADS:-}" ]]; then
    bash "$source_dir/scripts/stage-games.sh" "$root" "$CLAUX_GAME_DOWNLOADS"
fi
lb build
name=ClauxOS-0.3-preview-$architecture.iso
dd if="live-image-$architecture.hybrid.iso" of="$output_dir/$name.part" \
    bs=2M conv=fsync status=progress
chmod 644 "$output_dir/$name.part"
mv -- "$output_dir/$name.part" "$output_dir/$name"
(cd "$output_dir"; sha256sum "$name" > "$name.sha256"; sha256sum -c "$name.sha256")
