#!/bin/sh
# platform: macOS-only -- installs both packages in the 10.9.5 guest
set -eu
test "$(sw_vers -productVersion)" = 10.9.5
sudo -n installer -pkg "prerequisites/hypervisor-$(cat components/hypervisor/version).pkg" -target /
sudo -n installer -pkg "dist/qemu-$1.pkg" -target /
bin=/usr/local/mavergreen/bin
tmp=$(mktemp -d "/tmp/qemu-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
for arch in x86_64 i386 aarch64 ppc m68k; do
    exe="$bin/qemu-system-$arch"
    "$exe" --version > "$tmp/version"
    grep -F "version ${1%-mavericks.*}" "$tmp/version"
    "$exe" -device help > "$tmp/devices"
    "$exe" -accel help > "$tmp/accels"
    grep -qx tcg "$tmp/accels"
    if test "$arch" = x86_64; then
        grep -qx hvf "$tmp/accels"
        grep -F virtio-9p-pci "$tmp/devices"
        "$exe" -display help > "$tmp/display"
        grep -w cocoa "$tmp/display"
        "$exe" -netdev help > "$tmp/net"
        grep -w user "$tmp/net"
        /usr/bin/python build/vnc-smoke.py "$exe" "$tmp"
    fi
done
"$bin/qemu-img" create -f qcow2 "$tmp/test.qcow2" 16M
"$bin/qemu-img" info "$tmp/test.qcow2" > "$tmp/info"
grep 'file format: qcow2' "$tmp/info"
"$bin/qemu-nbd" --version
