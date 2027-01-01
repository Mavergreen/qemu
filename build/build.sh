#!/bin/sh
# platform: host-agnostic
set -eu
. "$(dirname "$0")/versions.sh"
cd "$REPO_ROOT"
. build/msc.sh
. "$SHIPYARD/mavericks_fetch.sh"
CL=$(sh build/fetch-clang22.sh)
JOBS=${JOBS:-4}
DEPS="$WORK/deps"
CROSS="$WORK/darwin.ini"
export DEPS CROSS JOBS CL
export CC="$CL/bin/clang" CXX="$CL/bin/clang++" AR="$CL/bin/llvm-ar" RANLIB="$CL/bin/llvm-ranlib"
export NM="$CL/bin/llvm-nm" STRIP="$CL/bin/llvm-strip"
export PKG_CONFIG_LIBDIR="$DEPS/lib/pkgconfig:$DEPS/share/pkgconfig" PKG_CONFIG_PATH=
export CFLAGS="-O2 -mmacosx-version-min=10.9" LDFLAGS="-fuse-ld=lld --ld-path=$CL/bin/ld64.lld"
mkdir -p "$WORK"
rm -rf "$WORK/view" "$WORK/runtime" "$WORK/objc" "$WORK/src" "$WORK/obj" "$WORK/framework" "$WORK/install" "$STAGE" "$DEPS"
mkdir -p "$WORK/src" "$WORK/obj" "$STAGE/bin" "$STAGE/share"
printf 'meson=%s\nninja=%s\n' "$(meson --version)" "$(ninja --version)" > "$WORK/build-tools.txt"
cat > "$CROSS" <<CROSSFILE
[binaries]
c = '$CC'
cpp = '$CXX'
objc = '$CC'
ar = '$AR'
strip = '$STRIP'
pkg-config = ['pkg-config', '--static']
[host_machine]
system = 'darwin'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
[properties]
needs_exe_wrapper = true
va_val_copy = false
pkg_config_libdir = '$PKG_CONFIG_LIBDIR'
[built-in options]
c_args = ['-O2', '-mmacosx-version-min=10.9']
objc_args = ['-mmacosx-version-min=10.9']
c_link_args = ['-fuse-ld=lld', '--ld-path=$CL/bin/ld64.lld']
objc_link_args = ['-fuse-ld=lld', '--ld-path=$CL/bin/ld64.lld']
CROSSFILE
sh build/deps.sh
sh build/recaulk.sh
pkg=$(sh build/fetch-hypervisor.sh "$WORK/download")
sh "$SHIPYARD/pkg_read.sh" payload "$pkg" dev.mavergreen.hypervisor "$WORK/framework"
frameworks="$WORK/framework/Library/Frameworks"
test -f "$frameworks/Hypervisor.framework/Headers/hv_vmx.h"
archive=qemu-$QEMU_VERSION.tar.xz
shipyard_fetch_verified "https://download.qemu.org/$archive" "$(cat components/qemu/sha256)" "$WORK/download" "$archive"
tar -xf "$WORK/download/$archive" -C "$WORK/src" --strip-components=1
rev=$(awk '$1=="revision" {print $3}' "$WORK/src/subprojects/dtc.wrap")
test "${#rev}" = 40
shipyard_fetch_verified "https://codeload.github.com/qemu/dtc/tar.gz/$rev" "$(cat components/qemu/dtc-sha256)" "$WORK/download" "dtc-$rev.tar.gz"
mkdir -p "$WORK/src/subprojects/dtc"
tar -xf "$WORK/download/dtc-$rev.tar.gz" -C "$WORK/src/subprojects/dtc" --strip-components=1
for patchfile in components/qemu/patches/*.patch; do patch -d "$WORK/src" -p1 < "$patchfile"; done

export CFLAGS="$CFLAGS -F$frameworks -ivfsoverlay $WORK/view/overlay.json"
export OBJCFLAGS="$CFLAGS -Werror=objc-method-access -DRECAULK_OBJC_PROVIDER_graphics_port"
export LDFLAGS="$LDFLAGS -F$frameworks"
export PKG_CONFIG="pkg-config --static"
cd "$WORK/obj"
"$WORK/src/configure" --cross-prefix= --cc="$CC" --objcc="$CC" --host-cc=cc \
  --prefix="$PREFIX" --disable-download --disable-docs --disable-werror --without-default-features \
  --target-list=x86_64-softmmu,i386-softmmu,aarch64-softmmu,ppc-softmmu,m68k-softmmu \
  --enable-system --enable-tools --enable-tcg --enable-hvf --enable-cocoa --enable-pixman \
  --enable-bochs --enable-cloop --enable-dmg --enable-parallels --enable-qcow1 --enable-qed \
  --enable-vdi --enable-vhdx --enable-vmdk --enable-vpc --enable-vvfat \
  --enable-fdt=internal --enable-install-blobs --enable-slirp --enable-virtfs --enable-vnc
make -j"$JOBS" install DESTDIR="$WORK/install"
root="$WORK/install$PREFIX"
for cmd in qemu-system-x86_64 qemu-system-i386 qemu-system-aarch64 qemu-system-ppc qemu-system-m68k qemu-img qemu-nbd; do
    cp "$root/bin/$cmd" "$STAGE/bin/"
    "$STRIP" -S "$STAGE/bin/$cmd"
done
cp -R "$root/share/qemu" "$STAGE/share/"
cp "$WORK/src/COPYING" "$WORK/src/COPYING.LIB" "$STAGE/share/qemu/"
OTOOL="$CL/bin/llvm-otool" sh "$REPO_ROOT/build/check-stage.sh" "$STAGE"
