#!/usr/bin/env bash
set -euo pipefail

. /etc/os-release
if [[ "$ID" != debian || "$VERSION_ID" != 13 || $(dpkg --print-architecture) != amd64 ]]; then
    echo "This installer targets Debian 13 amd64." >&2
    exit 1
fi
if [[ $(id -u) != 0 ]]; then
    echo "Run the UMU package installer as root." >&2
    exit 1
fi
directory=$(mktemp -d)
trap 'rm -rf -- "$directory"' EXIT
chmod 755 "$directory"
cd "$directory"
base=https://github.com/Open-Wine-Components/umu-launcher/releases/download/1.4.4
python_package=python3-umu-launcher_1.4.4-1_amd64_debian-13.deb
launcher_package=umu-launcher_1.4.4-1_all_debian-13.deb
for package in "$python_package" "$launcher_package"; do
    wget -q "$base/$package"
done
sha256sum -c <<EOF
602c4ac7210a54b835530f927b10c2781e51e294b1cf46448006e48fae66f232  $python_package
11a22c8125787e861355bf93953783f61420840fae6e9c0fd43c28dc01e0a947  $launcher_package
EOF
dpkg --add-architecture i386
apt-get update
apt-get install "./$python_package" "./$launcher_package"
