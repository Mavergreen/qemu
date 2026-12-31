#!/bin/sh
# platform: host-agnostic
set -eu
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$REPO_ROOT/build/msc.sh"
d="$(sh "$SHIPYARD_SCRIPTS/fetch_clang22.sh" "$REPO_ROOT/components/clang22")"
for b in clang clang++ ld64.lld llvm-ar llvm-ranlib llvm-otool llvm-nm llvm-lipo llvm-strings llvm-strip llvm-objdump; do
  [ -x "$d/bin/$b" ] || { echo "fetch-clang22: $d lacks bin/$b" >&2; exit 1; }
done
if [ "${CLANG22_HOST:-$(uname -s)}" = Linux ] || [ "${CLANG22_HOST:-}" = linux ]; then
  sdk="$(sh "$SHIPYARD_SCRIPTS/fetch_sdk.sh" --arch x86_64)"
  linked="$d/SDKs/MacOSX10.9.sdk"
  if [ ! -d "$linked" ] || [ "$(cd "$linked" && pwd -P)" != "$(cd "$sdk" && pwd -P)" ]; then
    "$d/bin/setup-sdk" "$sdk" >&2
  fi
fi
echo "$d"
