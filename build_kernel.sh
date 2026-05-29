#!/usr/bin/env bash

set -euo pipefail
set -x

if [ -z "${DISABLE_CONTAINER_CHECK:-}" ]; then
    ./container.sh ./build_kernel.sh
    exit 0
fi

clone()
{
    ./clone.sh \
        linux \
        https://git.kernel.org/pub/scm/linux/kernel/git/bcain/linux.git \
        759b718a4cefd3c5659c620e673e1b19ebff9b12 \
        patches/linux-include-linux-compiler-add-DEBUGGER-attribute-for-functions.patch
}

build()
{
    export CC_NO_DEBUG_MACROS=1

    flags="ARCH=hexagon CC=hexagon-unknown-linux-musl-clang LLVM=1 LLVM_IAS=1 HOSTCC=gcc"
    pushd $(readlink -f linux)
    rm -f .config
    make $flags sc8480xp_nsp0_defconfig -j$(nproc)

    scripts/config --enable CONFIG_EXT4_FS
    scripts/config --enable CONFIG_NETDEVICES
    scripts/config --enable CONFIG_VIRTIO_NET
    scripts/config --enable CONFIG_MAGIC_SYSRQ
    ## disable all modules
    sed -i -e 's/=m$/=n/' .config

    make $flags olddefconfig -j$(nproc)
    make $flags vmlinux -j$(nproc)

    # compile commands
    ./scripts/clang-tools/gen_compile_commands.py
    popd

    unset CC_NO_DEBUG_MACROS
}

output()
{
    mkdir -p out
    rsync ./linux/vmlinux out/vmlinux
}

clone
build
output
