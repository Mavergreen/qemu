#!/bin/sh
# platform: host-agnostic
set -eu
stage=${1:?stage directory}
hv=/Library/Frameworks/Hypervisor.framework/Versions/A/Hypervisor
for cmd in qemu-system-x86_64 qemu-system-i386 qemu-system-aarch64 qemu-system-ppc qemu-system-m68k qemu-img qemu-nbd; do
    bin="$stage/bin/$cmd"
    test -x "$bin"
    loads=$("${OTOOL:-otool}" -l "$bin")
    printf '%s\n' "$loads" | awk -v name="$cmd" -v hv="$hv" '
        $1=="cmd" {cmd=$2}
        $1=="version" && cmd=="LC_VERSION_MIN_MACOSX" && $2 ~ /^10\.9(\.0)?$/ {floor=1}
        $1=="minos" && cmd=="LC_BUILD_VERSION" && $2 ~ /^10\.9(\.0)?$/ {floor=1}
        $1=="name" && cmd ~ /DYLIB$/ {
            if ($2==hv && cmd=="LC_LOAD_DYLIB") {strong=1; next}
            if ($2 ~ /Hypervisor\.framework/ || $2 !~ /^\/(usr\/lib|System\/Library)\//) {
                print name, "unexpected dependency",cmd,$2 > "/dev/stderr"
                bad=1
            }
        }
        END {
            if (!floor) print name,"missing Mavericks deployment target" > "/dev/stderr"
            if (name=="qemu-system-x86_64" && !strong) {
                print name,"missing strong Hypervisor load" > "/dev/stderr"
                bad=1
            }
            exit bad || !floor
        }'
done
for file in bios-256k.bin kvmvapic.bin linuxboot_dma.bin vgabios-stdvga.bin efi-e1000.rom edk2-x86_64-code.fd edk2-aarch64-code.fd openbios-ppc keymaps/en-us; do
    test -s "$stage/share/qemu/$file" || { echo "Missing firmware or keymap $file" >&2; exit 1; }
done
