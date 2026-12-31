#!/bin/sh
# platform: host-agnostic
set -eu
. ./build/msc.sh
. "$SHIPYARD/mavericks_fetch.sh"
: "${WORK:?}" "${DEPS:?}" "${CROSS:?}" "${JOBS:?}" "${PKG_CONFIG_LIBDIR:?}"
: "${CC:?}" "${CXX:?}" "${AR:?}" "${RANLIB:?}" "${CFLAGS:?}" "${LDFLAGS:?}"
export PKG_CONFIG_PATH=
export MAVERICKS_SOURCE_CACHE="${MAVERICKS_SOURCE_CACHE:-$WORK/download}"
mkdir -p "$WORK" "$DEPS"
src=$(mktemp -d "$WORK/dependencies.XXXXXX")

unpack() (
  . "./components/$1/version"
  archive=${URL##*/}
  shipyard_fetch_verified "$URL" "$SHA256" "$MAVERICKS_SOURCE_CACHE" "$archive"
  mkdir "$src/$1"
  tar -xf "$MAVERICKS_SOURCE_CACHE/$archive" --strip-components=1 -C "$src/$1"
)

autotools() (
  package=$1
  shift
  cd "$src/$package"
  build=$(CC_FOR_BUILD=cc sh ./config.guess)
  ./configure --host=x86_64-apple-darwin13 --build="$build" \
    --prefix="$DEPS" --disable-shared --enable-static "$@"
  if [ "$package" = pcre2 ]; then
    make -j"$JOBS" install-libLTLIBRARIES install-pkgconfigDATA \
      install-includeHEADERS install-nodist_includeHEADERS
  else
    make -j"$JOBS" install
  fi
)

meson_static() (
  package=$1
  shift
  out="$src/$package-build"
  meson setup "$out" "$src/$package" --cross-file "$CROSS" \
    --prefix "$DEPS" --libdir lib --buildtype release --default-library static \
    --wrap-mode nodownload "$@"
  if [ "$package" = slirp ]; then
    meson compile -C "$out" -j "$JOBS" slirp
  else
    meson compile -C "$out" -j "$JOBS"
  fi
  meson install -C "$out" --no-rebuild
)

for package in libffi pcre2 glib pixman slirp; do
  unpack "$package"
done
(
  . ./components/proxy-libintl/version
  sh "$SHIPYARD/fetch_pinned_source.sh" "$REPO" "$DIGEST" "$SHA256" \
    "$src/glib/subprojects/proxy-libintl"
)
[ $? -eq 0 ] || exit 1

autotools libffi --disable-docs --disable-multi-os-directory
autotools pcre2 --enable-unicode
meson_static glib -Dauto_features=disabled -Dtests=false -Dxattr=false
meson_static pixman -Dtests=disabled -Ddemos=disabled -Dgtk=disabled -Dlibpng=disabled
meson_static slirp

for name in ffi pcre2-8 intl glib-2.0 pixman-1 slirp; do
  test -s "$DEPS/lib/lib$name.a" || { echo "Missing static lib$name.a" >&2; exit 1; }
done
flags=$(pkg-config --static --cflags --libs slirp glib-2.0 pixman-1)
cat > "$src/check.c" <<'CHECK'
#include <glib.h>
#include <pixman.h>
#include <libslirp.h>
int main(void) {
  g_print("%s %s\n", slirp_version_string(), pixman_version_string());
  return 0;
}
CHECK
"$CC" $CFLAGS "$src/check.c" $LDFLAGS $flags -o "$src/check"
rm -rf "$src"
