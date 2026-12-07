#!/bin/bash
# Run as root inside the Ubuntu-22.04 WSL distro. Installs OpenHarmony build prerequisites + repo + git-lfs.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl wget git git-lfs python3 python3-pip python3-setuptools \
  python-is-python3 build-essential gcc g++ make bc bison flex gperf zip unzip xz-utils zlib1g-dev libssl-dev libelf-dev \
  libncurses5 libtinfo5 libncurses5-dev ccache ruby default-jdk-headless genext2fs liblz4-tool mtd-utils mtools dosfstools \
  e2fsprogs f2fs-tools u-boot-tools scons libglib2.0-dev libpixman-1-dev libxml2-dev libboost-all-dev pkg-config \
  autoconf automake libtool cpio kmod rsync dwarves gdisk parted openssl gnupg file locales tzdata xorriso grub-pc-bin \
  grub-efi-amd64-bin busybox-static gcc-arm-linux-gnueabi gcc-arm-none-eabi
# Host tools called by third_party install.sh / GN actions in the product build (e.g. libtiff install.sh
# runs autogen.sh + configure + cmake) + official OpenHarmony Ubuntu 22.04 package list.
apt-get install -y --no-install-recommends cmake ninja-build meson libtool-bin texinfo nasm yasm gettext autopoint \
  help2man re2c swig device-tree-compiler xxd squashfs-tools default-jdk default-jre python3-distutils python3-venv \
  apt-utils binutils binutils-dev gnutls-bin lib32ncurses5-dev libffi-dev libx11-dev libgl1-mesa-dev lib32z1-dev \
  xsltproc x11proto-core-dev libc6-dev-i386 libdwarf-dev jfsutils reiserfsprogs xfsprogs libtinfo-dev libncursesw5 \
  doxygen libxinerama-dev libxcursor-dev libxrandr-dev libxi-dev m4 perl tar libfl-dev
locale-gen en_US.UTF-8 || true
curl -fsSL https://gitee.com/oschina/repo/raw/fork_flow/repo-py3 -o /usr/local/bin/repo || \
  curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o /usr/local/bin/repo
chmod +x /usr/local/bin/repo
pip3 install -q requests 'setuptools<70' kconfiglib pycryptodome ecdsa pyyaml jinja2 six testresources || true
# OpenHarmony exige /bin/sh = bash (porting.sh de musl sans shebang : sous dash, l'override cortex_m
# de crtplus.c est sauté et le SDK échoue sur __aeabi_unwind_cpp_pr0).
echo "dash dash/sh boolean false" | debconf-set-selections
dpkg-reconfigure dash || true
[ "$(readlink -f /bin/sh)" = /usr/bin/bash ] || ln -sf bash /bin/sh
echo PREREQS_OK
