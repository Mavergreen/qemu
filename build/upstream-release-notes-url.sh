#!/bin/sh
# platform: host-agnostic
set -eu
printf 'https://wiki.qemu.org/ChangeLog/%s\n' "${1%.*}"
