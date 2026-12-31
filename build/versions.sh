# platform: host-agnostic
#   usage: . build/versions.sh
: "${REPO_ROOT:=$(cd "$(dirname "$0")/.." && pwd)}"
QEMU_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/UPSTREAM_VERSION")"
CLANG22_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/components/clang22/version")"
HYPERVISOR_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/components/hypervisor/version")"
WORK="${MAVERICKS_BUILD_ROOT:-${TMPDIR:-/tmp}/mm-build}/mavergreen-qemu"
SHORT=qemu
PREFIX=/usr/local/mavergreen/qemu
STAGE="$WORK/stage"
IDENTIFIER=dev.mavergreen.qemu
export REPO_ROOT QEMU_VERSION CLANG22_VERSION HYPERVISOR_VERSION WORK PREFIX STAGE SHORT IDENTIFIER
