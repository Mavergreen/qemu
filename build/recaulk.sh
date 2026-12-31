#!/bin/sh
# platform: host-agnostic
set -eu
. "$(dirname "$0")/versions.sh"
. "$REPO_ROOT/build/msc.sh"
. "$REPO_ROOT/components/recaulk/source"
sh "$SHIPYARD/fetch_pinned_source.sh" "$REPO" "$DIGEST" "$SHA256" "$WORK/recaulk-src"
case $(uname -s) in
    Linux) fetch=fetch_product_tar.sh ;;
    Darwin) fetch=fetch_product_pkg.sh ;;
    *) exit 1 ;;
esac
sh "$SHIPYARD/$fetch" recaulk "$(cat "$REPO_ROOT/components/recaulk/version")" "$WORK/recaulk"
export SDK="$CL/SDKs/MacOSX10.9.sdk"
"$WORK/recaulk/bin/recaulk-materialize" --sdk "$SDK" --out "$WORK/view" \
    --recipes "$WORK/recaulk-src/sdk-metadata/recipes.json" \
    --recipe appkit-screen-safe-area-v1 --recipe appkit-graphics-port-v1 \
    --recipe appkit-about-panel-v1 --recipe appkit-pasteboard-v2 \
    --recipe appkit-cell-properties-v5 --recipe appkit-window-v2 \
    --recipe appkit-event-v2 --recipe carbon-right-command-v1 --recipe iokit-main-port-v1
export MAVERICKS_ROOT="$WORK/recaulk-src" MAVERICKS_OBJC_CLANG_PREFIX="$CL"
sh "$MAVERICKS_ROOT/build/build-objc.sh" "$WORK/runtime" "$WORK/objc"
