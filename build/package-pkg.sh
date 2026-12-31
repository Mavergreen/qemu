#!/bin/sh
# platform: host-agnostic
#   usage: package-pkg.sh     prints the path of dist/qemu-<version>.pkg
#          QEMU_UPDATER_APP may name a previously built qemu-updater.app.
set -eu
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$REPO_ROOT/build/versions.sh"
. "$REPO_ROOT/build/lib.sh"
export COPYFILE_DISABLE=1
die() { echo "package-pkg: $*" >&2; exit 1; }
for cmd in qemu-system-x86_64 qemu-system-i386 qemu-system-aarch64 qemu-system-ppc qemu-system-m68k qemu-img; do
  [ -x "$STAGE/bin/$cmd" ] || die "missing $STAGE/bin/$cmd, run build/build.sh first"
done
[ -s "$STAGE/share/qemu/bios-256k.bin" ] || die "missing QEMU firmware in $STAGE/share/qemu"
[ -s "$WORK/build-tools.txt" ] || die "missing $WORK/build-tools.txt"
VER="$(sh "$SHIPYARD_SCRIPTS/resolve-version.sh" "$(sh "$SHIPYARD_SCRIPTS/release-mode.sh")")"
app="${QEMU_UPDATER_APP:-$(sh "$REPO_ROOT/build/build-updater.sh" "$VER" "$WORK/updater")}"
[ -x "$app/Contents/MacOS/$SHORT-updater" ] || die "missing updater executable in $app"

pr="$WORK/pkgroot"; scr="$WORK/pkg-scripts"; comp="$WORK/$SHORT-component.pkg"
dist="$REPO_ROOT/dist"; pkg="$dist/$SHORT-$VER.pkg"
rm -rf "$pr" "$scr" "$comp"
mkdir -p "$pr$(dirname "$PREFIX")" "$dist"
cp -R "$STAGE" "$pr$PREFIX"
find "$pr" -name '._*' -delete
sh "$SHIPYARD_SCRIPTS/stage_product.sh" --stage "$pr" --product "$SHORT" --name "QEMU for Mavericks" \
  --version "$VER" --scripts-out "$scr" --updater-app "$app" --requires "hypervisor>=$HYPERVISOR_VERSION" >&2
sh "$SHIPYARD_SCRIPTS/build_component_pkg.sh" --root "$pr" --identifier "$IDENTIFIER" --version "$VER" \
  --install-location / --scripts "$scr" --out "$comp" >&2
rm -f "$dist"/qemu-*.pkg "$dist"/build-info-*.txt
sh "$SHIPYARD_SCRIPTS/set_install_floor.sh" --identifier "$IDENTIFIER" --title "QEMU for Mavericks $VER" \
  --component "$comp" --out "$pkg" --min-os 10.9.5 --host-arch x86_64 --require-scripts >&2
rm -f "$comp"

set -- variant=release arch=x86_64 prefix="$PREFIX" pkg="${pkg##*/}" identifier="$IDENTIFIER" \
  recaulk="$(cat "$REPO_ROOT/components/recaulk/version")" qemu="$QEMU_VERSION" clang22="$CLANG22_VERSION" hypervisor="$HYPERVISOR_VERSION"
for pin in "$REPO_ROOT"/components/*/version; do
  dep="${pin%/version}"; dep="${dep##*/}"
  case "$dep" in clang22|hypervisor|recaulk) continue ;; esac
  version="$(sed -n 's/^VERSION=//p' "$pin")"
  [ -n "$version" ] || die "no VERSION in $pin"
  set -- "$@" "$dep=$version"
done
while IFS= read -r line; do set -- "$@" "$line"; done < "$WORK/build-tools.txt"
sh "$SHIPYARD_SCRIPTS/build-info.sh" "$dist/build-info-release.txt" "$@"
printf '%s\n' "$pkg"
