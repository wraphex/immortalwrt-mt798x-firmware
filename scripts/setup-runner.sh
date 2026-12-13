#!/usr/bin/env bash
#
# Install build dependencies, set the timezone, prepare /workdir.
# Called by .github/workflows/build.yml; local runs need sudo.
#
set -euo pipefail

: "${TZ:=Asia/Shanghai}"

# Free disk by dropping toolchains we never use. Third party apt sources are
# removed too, but the distro's own list must stay: on Ubuntu 24.04 the only
# source lives in /etc/apt/sources.list.d/ubuntu.sources, so wiping the whole
# directory leaves apt without a single repository.
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc
sudo find /etc/apt/sources.list.d -maxdepth 1 -type f ! -name 'ubuntu.sources' -delete 2>/dev/null || true

export DEBIAN_FRONTEND=noninteractive
sudo -E apt-get -qq update

# Without a usable package index every install below fails one by one with
# "has no installation candidate", which is hard to read; catch it here instead.
if ! apt-cache show build-essential >/dev/null 2>&1; then
  echo "ERROR: apt has no usable package index; check /etc/apt/sources.list.d" >&2
  exit 1
fi

PACKAGES=(
  ack antlr3 aria2 asciidoc autoconf automake autopoint binutils bison
  build-essential bzip2 ccache cmake cpio curl device-tree-compiler fastjar
  flex gawk gettext gcc-multilib g++-multilib git gperf haveged help2man
  intltool libc6-dev-i386 libelf-dev libglib2.0-dev libgmp3-dev libltdl-dev
  libmpc-dev libmpfr-dev libncurses5-dev libncursesw5-dev libreadline-dev
  libssl-dev libtool lrzsz mkisofs msmtp nano ninja-build p7zip p7zip-full
  patch pkgconf python3 python3-pip libpython3-dev qemu-utils
  rsync scons squashfs-tools subversion swig texinfo uglifyjs upx-ucl unzip
  vim wget xmlto xxd zlib1g-dev time gn
)

# Only install what this image actually ships: the list is shared across runner
# images on purpose, so anything the current image dropped is skipped and named.
available=()
missing=()
for pkg in "${PACKAGES[@]}"; do
  if apt-cache show "$pkg" >/dev/null 2>&1; then
    available+=("$pkg")
  else
    missing+=("$pkg")
  fi
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Not available on this image, skipping: ${missing[*]}"
fi
sudo -E apt-get -qq install -y "${available[@]}"

sudo -E apt-get -qq autoremove --purge
sudo -E apt-get -qq clean
sudo timedatectl set-timezone "$TZ"

sudo mkdir -p /workdir
sudo chown "$USER:$(id -gn)" /workdir

df -Th
