#!/bin/sh
# platform: host-agnostic
#   usage: build-updater.sh VERSION OUTDIR
set -eu
[ "$#" -eq 2 ] || { echo "usage: build-updater.sh VERSION OUTDIR" >&2; exit 2; }
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$REPO_ROOT/build/msc.sh"
exec sh "$SHIPYARD_SCRIPTS/build_updater.sh" --product qemu --display-name "QEMU for Mavericks" \
  --confirm-title "QEMU for Mavericks updated" \
  --confirm-body "Restart running QEMU virtual machines to use the new version." \
  --pubkey "$REPO_ROOT/updater/ed25519_key.pub" --version "$1" \
  --clang22-pin "$REPO_ROOT/components/clang22" --arch x86_64 --generic-icon --out-dir "$2"
