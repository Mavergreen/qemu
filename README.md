# QEMU for Mavericks

A port of QEMU 11 for Intel Macs running OS X 10.9.5. Install [Hypervisor for Mavericks](https://github.com/Mavergreen/hypervisor/releases) first. The installer checks its minimum version. Commands live in `/usr/local/mavergreen/bin`.

To open a Cocoa window and boot an x86-64 installer image, run

```sh
qemu-system-x86_64 -accel hvf -display cocoa -m 2048 -cdrom installer.iso
```

Use `-accel tcg` for software emulation. The package targets x86_64, i386, aarch64, ppc and m68k and includes qemu-img and qemu-nbd. The x86_64 emulator requires Hypervisor.framework even for TCG. VNC, user networking and virtio-9p are enabled.

## Building

Use the Linux build environment in [.github/workflows/release.yml](.github/workflows/release.yml). Set `SHIPYARD_SCRIPTS` to Shipyard's scripts directory and `MAVERICKS_BUILD_ROOT` to an absolute scratch directory. Run `sh build/build.sh` then `sh build/package-pkg.sh`. See [INGREDIENTS.md](INGREDIENTS.md) for pins.

## Acceptance

The release workflow installs both packages in a Mavericks VM and checks the commands, accelerators, devices and qcow2 operations. Before publishing a first build, also test the package on a MacBookPro10,1 running 10.9.5.

1. Boot a Linux guest with HVF and Cocoa. Verify firmware output and keyboard input, then shut the guest down cleanly.
2. Share a temporary directory using `-virtfs local,path=/path/to/test,mount_tag=host,security_model=none,readonly=on`. In the guest, run `mount -t 9p -o trans=virtio,version=9p2000.L host /mnt` and compare a known file.
3. Boot matching images with TCG on i386, aarch64, ppc and m68k. Record the QEMU version, machine, image and observed console output.
