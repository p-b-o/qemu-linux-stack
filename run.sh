#!/usr/bin/env bash

set -euo pipefail

if [ $# -lt 1 ]; then
    echo "usage: qemu_hexagon_cmd"
    exit 1
fi

set -x

[ -v INIT ] || INIT=

num_cpus=1

# append:
# - mem= is required, as linux hexagon does not read memory size from
# device tree but only from command line. With 1G of DDR (starting at
# 0x80000000), linux owns 0xa0000000-0xc0000000. Use same value as
# sc8480xp_nsp0_defconfig.
# - console is pl011 (ttyAMA0)

exec "$@" \
-serial mon:stdio \
-nographic \
-netdev user,id=vnet \
-device virtio-net-device,netdev=vnet \
-M sc8480xp-nsp0 \
-m 1G \
-bios ./out/loadlinux \
-kernel ./out/vmlinux \
-drive format=raw,file=./out/host.ext4,if=virtio \
-smp $num_cpus \
-append "console=ttyAMA0 mem=480M maxcpus=$num_cpus nokaslr root=/dev/vda rw init=/init -- $INIT"
