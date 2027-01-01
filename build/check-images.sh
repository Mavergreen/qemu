#!/bin/sh
# platform: host-agnostic
set -eu
bin=$1
tmp=$2
img="$bin/qemu-img"

"$img" create -f qcow2 "$tmp/test.qcow2" 16M
"$img" info "$tmp/test.qcow2" > "$tmp/info"
grep 'file format: qcow2' "$tmp/info"

printf 'First sector\n' > "$tmp/marker"
dd if="$tmp/marker" of="$tmp/input.raw" bs=512 conv=sync
printf 'Last sector\n' > "$tmp/marker"
dd if="$tmp/marker" of="$tmp/input.raw" bs=512 seek=2047 conv=sync,notrunc
"$img" convert -f raw -O vmdk "$tmp/input.raw" "$tmp/test.vmdk"
"$img" info "$tmp/test.vmdk" > "$tmp/info"
grep -x 'file format: vmdk' "$tmp/info"
"$img" convert -f vmdk -O raw "$tmp/test.vmdk" "$tmp/output.raw"
cmp "$tmp/input.raw" "$tmp/output.raw"

for arch in x86_64 i386 aarch64 ppc m68k; do
    "$bin/qemu-system-$arch" -machine none -drive format=help > "$tmp/formats"
    for format in bochs cloop dmg parallels qcow qed vdi vhdx vmdk vpc vvfat; do
        grep '^Supported formats:' "$tmp/formats" | grep -wq "$format" || {
            echo "$arch missing $format" >&2
            exit 1
        }
    done
done
