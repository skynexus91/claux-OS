#!/usr/bin/env bash
set -euo pipefail

iso=${1:?Pass the ISO path}
firmware=${2:-bios}
disk=${3:-}
socket=${CLAUX_QMP_SOCKET:-}
emulator=qemu-system-x86_64
accel=tcg
cpu=()
if [[ "$firmware" == i386 ]]; then
    emulator=qemu-system-i386
    cpu=(-cpu n270)
elif [[ -r /dev/kvm && -w /dev/kvm ]]; then
    accel=kvm
    cpu=(-cpu host)
fi
args=(-machine "q35,accel=$accel" "${cpu[@]}" -m "${CLAUX_VM_MEMORY:-3072}" -smp 2 -nic user -device qemu-xhci -device usb-tablet)
if [[ "$iso" != "-" ]]; then
    if [[ "${CLAUX_VM_MEDIA:-cd}" == usb ]]; then
        args+=(-drive "id=liveusb,if=none,format=raw,readonly=on,file=$iso"
               -device usb-storage,drive=liveusb,bootindex=1)
    else
        args+=(-boot order=c,once=d -cdrom "$iso")
    fi
fi
if [[ "$firmware" == uefi ]]; then
    vars=${CLAUX_OVMF_VARS:-}
    if [[ -z "$vars" ]]; then
        vars=$(mktemp)
        cp /usr/share/OVMF/OVMF_VARS_4M.fd "$vars"
        trap 'rm -f -- "$vars"' EXIT
    fi
    args+=(-drive if=pflash,unit=0,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd
           -drive "if=pflash,unit=1,format=raw,file=$vars")
elif [[ "$firmware" != bios && "$firmware" != i386 ]]; then
    echo "Use bios, uefi or i386." >&2
    exit 1
fi
if [[ -n "$disk" ]]; then
    args+=(-drive "if=virtio,format=qcow2,file=$disk")
fi
if [[ -n "$socket" ]]; then
    args+=(-display none -qmp "unix:$socket,server=on,wait=off")
fi
"$emulator" "${args[@]}"
