#!/bin/sh
# platform: host-agnostic
set -eu
. "$(dirname "$0")/versions.sh"
. "$REPO_ROOT/build/msc.sh"
sh "$SHIPYARD_SCRIPTS/fetch-release-pkg.sh" hypervisor "$HYPERVISOR_VERSION" "hypervisor-$HYPERVISOR_VERSION.pkg" "$1"
