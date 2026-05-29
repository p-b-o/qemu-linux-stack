#!/usr/bin/env bash

set -euo pipefail
set -x

if [ -z "${DISABLE_CONTAINER_CHECK:-}" ]; then
    ./container.sh ./build_h2.sh
    exit 0
fi

# patches from:
# https://github.com/qualcomm/qemu-hexagon-testing/tree/b8d6adf061cb805ac35c887a6d2a786ac1e49605/h2_builds/patches

clone()
{
    ./clone.sh \
        h2 \
        https://github.com/qualcomm/hexagon-hypervisor.git \
        ce77e35d815c2cbd72a3967f058f8a60083a7d5c \
        patches/h2-0001-h2-loadlinux-set-syscfg-through-the-hwconfig-trap.patch \
        patches/h2-0002-h2-capture-boot-registers-and-forward-a-DTB-address-.patch \
        patches/h2-0003-h2-add-SHUTDOWN_AFTER_GUEST_EXIT-build-option.patch \
        patches/h2-0004-h2-express-guest-physical-fences-in-page-numbers.patch \
        patches/h2-0005-h2-loadlinux-give-the-Linux-VM-a-VCPU-for-every-runn.patch \
        patches/h2-0006-h2-loadlinux-let-the-Linux-VM-make-the-hwconfig-trap.patch \
        patches/h2-0007-h2-report-success-when-shutting-down-after-guest-exi.patch \
        patches/h2-0008-h2-vmwork-keep-VMWORK-set-while-guest-interrupts-are.patch
}

build()
{
    pushd $(readlink -f h2)

    export PATH=/opt/hexagon-sdk/bin/:$PATH

    # QEMU machine sc8480xp-nsp0 (SC8480XP NSP), from:
    # https://github.com/qualcomm/qemu-hexagon-testing/blob/b8d6adf061cb805ac35c887a6d2a786ac1e49605/h2_builds/configs/sc8480xp-nsp0.mk
    ARCHV=81
    sc8480xp_nsp0_config="ARCHV=$ARCHV H2K_LOAD_ADDR=0x8d900000 H2K_GUEST_START=0x8f000000"
    sc8480xp_nsp0_linux_config="LINUX_LINK_ADDR=0xa0000000"

    intercept-build --append \
    make -j$(nproc) \
    USE_PKW=0 TARGET=opt NULL_ANGEL_TRAP=1 SHUTDOWN_AFTER_GUEST_EXIT=1 \
    $sc8480xp_nsp0_config \
    build

    INSTALLPATH=$(pwd)/artifacts/v${ARCHV}/opt/install
    KERNELPATH=$(pwd)/artifacts/v${ARCHV}/opt/build/kernel
    intercept-build --append \
    make -C linux -j$(nproc) INSTALLPATH=$INSTALLPATH KERNELPATH=$KERNELPATH \
    USE_PKW=0 NO_LOAD=1 \
    NULL_ANGEL_TRAP=1 SHUTDOWN_AFTER_GUEST_EXIT=1 \
    $sc8480xp_nsp0_config $sc8480xp_nsp0_linux_config \
    loadlinux

    sed -i compile_commands.json -e 's/"cc/"hexagon-clang/'
    popd
}

output()
{
    mkdir -p out
    rsync h2/linux/loadlinux out/loadlinux
}

clone
build
output
