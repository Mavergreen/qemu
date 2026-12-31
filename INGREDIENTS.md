# QEMU build ingredients

QEMU comes from download.qemu.org. Its release archive includes the firmware, keymaps and a subproject reference to the device tree compiler. The archive and the referenced dtc source each have a SHA-256 pin. A version bump requires checking both against the new sources. Renovate tracks the 11.x release line.

Linux CI uses Shipyard's pinned MacOSX10.9.sdk and Sparkle, plus the compiler, linker, C runtime backfills and Mach-O readers in Mavergreen clang22. The host provides GNU make, Ninja, pkg-config, Python and gettext tools. CI selects Meson 1.11.1. The package records the Meson and Ninja versions.

The build links static GLib, proxy-libintl, PCRE2, libffi, pixman and libslirp. Their version files carry archive hashes. Renovate tracks upstream versions. Changes to source archives require a matching hash before the build can pass. The SDK supplies zlib and iconv. Hypervisor is a separate required package, verified against its release checksums.

Recaulk batches releases. Until one includes the Cocoa and IOKit recipes, use its released materializer with the pinned source tree's recipes and build-objc.sh. Retire the source pin when the released archive includes both. The Darwin build patch limits upstream's Apple resource and signing commands to Mac build hosts. The Cocoa link patch selects the Recaulk graphics context provider for system emulators.

## Versioning

- port

## Trust

- trust: none: QEMU is configured without TLS backends.

## Declared state

- upstream: UPSTREAM_VERSION
- qemu-source: components/qemu/sha256
- dtc: components/qemu/dtc-sha256
- clang22: components/clang22/version
- hypervisor: components/hypervisor/version
- recaulk: components/recaulk/version
- recaulk-source: components/recaulk/source
- glib: components/glib/version
- libffi: components/libffi/version
- pcre2: components/pcre2/version
- pixman: components/pixman/version
- proxy-libintl: components/proxy-libintl/version
- slirp: components/slirp/version

## Conformance deviations

- no-standalone: The emulators require the separately installed Hypervisor framework and kernel extension on Mavericks.
- hold: First release awaits HVF, Cocoa, virtio-9p and TCG boot checks on a MacBookPro10,1 running Mavericks. Until these pass, publish no package.
