# QEMU for Mavericks

A port of QEMU 11 for Intel Macs running OS X 10.9.5. Install [Hypervisor for Mavericks](https://github.com/Mavergreen/hypervisor/releases) first. The installer checks its minimum version. On a real Mac, enable [bare-metal opt-in](https://github.com/Mavergreen/hypervisor#bare-metal-opt-in) before using HVF. Commands live in `/usr/local/mavergreen/bin`.

To open a Cocoa window and boot an x86-64 installer image, run

```sh
qemu-system-x86_64 -accel hvf -display cocoa -m 2048 -cdrom installer.iso
```

Use `-accel tcg` for software emulation. The package targets x86_64, i386, aarch64, ppc and m68k and includes qemu-img and qemu-nbd. The x86_64 emulator requires Hypervisor.framework even for TCG. VNC, user networking and virtio-9p are enabled.

### Disk images

The emulators and qemu-img support VMDK, VDI, VHD (vpc), VHDX, Parallels, QCOW, QED, Bochs, cloop, DMG and vvfat in addition to raw and qcow2. To convert a VMware disk to a new qcow2 image and compare its contents, run

```sh
qemu-img convert -f vmdk -O qcow2 disk.vmdk disk.qcow2
qemu-img compare -f vmdk -F qcow2 disk.vmdk disk.qcow2
```

## Building

Use the Linux build environment in [.github/workflows/release.yml](.github/workflows/release.yml). Set `SHIPYARD_SCRIPTS` to Shipyard's scripts directory and `MAVERICKS_BUILD_ROOT` to an absolute scratch directory. Run `sh build/build.sh` then `sh build/package-pkg.sh`. See [INGREDIENTS.md](INGREDIENTS.md) for pins.

## Acceptance

The release workflow installs both packages in a Mavericks VM and checks the commands, accelerators, devices, disk drivers, qcow2 creation and a raw-to-VMDK-to-raw round trip. Before publishing a first build, also test the package on a MacBookPro10,1 running 10.9.5.

1. Boot a Linux guest with HVF and Cocoa. Verify firmware output and keyboard input, then shut the guest down cleanly.
2. Share a temporary directory using `-virtfs local,path=/path/to/test,mount_tag=host,security_model=none,readonly=on`. In the guest, run `mount -t 9p -o trans=virtio,version=9p2000.L host /mnt` and compare a known file.
3. Boot matching images with TCG on i386, aarch64, ppc and m68k. Record the QEMU version, machine, image and observed console output.

For a repeatable Cocoa keyboard check, build a small test disk with NASM. In a fresh directory with the disk image, start QEMU on the prepared test Mac.

```sh
nasm -f bin acceptance/keyboard.asm -o key.img
qemu-system-x86_64 -machine pc -accel hvf -cpu host -display cocoa -nic none \
    -serial file:serial.out -drive file=key.img,format=raw,snapshot=on
```

Check that SeaBIOS and the entire keyboard prompt are visible, including the first line on a Retina screen. Press lowercase `k`. The guest should write `k` to `serial.out` and power off with QEMU exiting successfully.

For the TCG checks use the TuxBoot 20241119 Buildroot kernels and ext4 images pinned in QEMU's `tests/functional/<target>/test_tuxrun.py`. Attach the uncompressed root filesystem as a virtio block device in snapshot mode and boot with `root=/dev/vda`. Look for `tuxtest login:` on the serial console.

| Target | Image | Machine | CPU | Console |
| --- | --- | --- | --- | --- |
| i386 | i386 | q35 | coreduo | ttyS0 |
| aarch64 | arm64 | virt | cortex-a57 | ttyAMA0 |
| ppc | ppc32 | ppce500 | e500mc | ttyS0 |
| m68k | m68k | virt | m68040 | ttyS0 |
