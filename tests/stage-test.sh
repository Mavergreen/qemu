#!/bin/sh
# platform: host-agnostic
set -eu
cd "$(dirname "$0")/.."
t=$(mktemp -d "${TMPDIR:-/tmp}/qemu-test.XXXXXX")
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/share/qemu/keymaps"
for name in x86_64 i386 aarch64 ppc m68k; do touch "$t/bin/qemu-system-$name"; done
touch "$t/bin/qemu-img" "$t/bin/qemu-nbd"
chmod +x "$t"/bin/*
for file in bios-256k.bin kvmvapic.bin linuxboot_dma.bin vgabios-stdvga.bin efi-e1000.rom edk2-x86_64-code.fd edk2-aarch64-code.fd openbios-ppc keymaps/en-us; do
    echo fixture > "$t/share/qemu/$file"
done
export OTOOL="$t/otool"
cat > "$OTOOL" <<'TOOL'
#!/bin/sh
echo "cmd LC_VERSION_MIN_MACOSX"
echo "version ${FLOOR:-10.9}"
echo "cmd LC_LOAD_DYLIB"
echo "name ${LIB:-/usr/lib/libSystem.B.dylib} (offset 24)"
if test "${2##*/}" = qemu-system-x86_64; then
    echo "cmd ${LOAD:-LC_LOAD_DYLIB}"
    echo "name ${HV:-/Library/Frameworks/Hypervisor.framework/Versions/A/Hypervisor} (offset 24)"
fi
TOOL
chmod +x "$OTOOL"
sh build/check-stage.sh "$t"
reject() {
    if env "$@" sh build/check-stage.sh "$t" 2>/dev/null; then echo "unexpected pass $*" >&2; exit 1; fi
}
reject LOAD=LC_LOAD_WEAK_DYLIB
reject HV=/System/Library/Frameworks/Hypervisor.framework/Versions/A/Hypervisor
reject LIB=/opt/pkg/lib/libglib.dylib
reject FLOOR=10.10
rm "$t/share/qemu/openbios-ppc"
reject
