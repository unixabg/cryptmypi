# cryptmypi 5.x design

Status: milestone 1 is done. A velvet-os trixie image was written to the
internal drive of a Samsung Chromebook 4 (XE310XBA) and boots. The same works with
a forky image on an HP Chromebook 11MK G9 EE (kukui) and on an Edugear Chromebook
M (veyron).

## Goal

Take a prebuilt image, change it with a recipe, and write it to a device.
The base image makes the hardware work, the recipe decides what the machine
is for:

| Base image | Recipe | Result |
|---|---|---|
| velvet-os `chromebook_x86_uefi` | kiosk | boots to one web page |
| velvet-os `chromebook_x86_uefi` | encrypted laptop | asks for a passphrase at boot |
| Raspberry Pi OS | encrypted + dropbear | can be unlocked over ssh, as in 4.x |

4.x already works this way for Raspberry Pi images. 5.x keeps the profile
directory and the hooks, and removes the assumption that the target is a Pi.
Profiles for 4.x do not work with 5.x. 4.x stays available on the branch `4.x`.

## The result

What you end up with is a USB stick, or another disk, which boots straight into
the finished system. There is no installer and nothing to set up by hand. With
a target name ending in `.img` the same result is written to an image file.

For milestone 1:

```
sudo ./cryptmypi.sh --device /dev/sdX examples/chromebook_x86_uefi-basic
```

| Partition | Contents |
|---|---|
| 1 EFI | grub, installed for this device |
| 2 /boot | kernel and initramfs of the velvet-os image, new grub.cfg |
| 3 root | new btrfs filesystem as large as the stick allows, with the hostname from the recipe |

Put the stick in the Chromebook and it boots to the velvet-os desktop, with the
new hostname. Later recipes change what is in partition 3: a kiosk boots to a
web page, an encrypted laptop asks for a passphrase first.

## Files

- `boards/<board>.conf`: the hardware facts, one file for each kind of image
- `examples/<board>-<purpose>/cryptmypi.conf`: the recipe
- `hooks/NNNN-recipe-<name>.hook`: the hooks which recipes can use
- the other files in `hooks/`: the stages
- `functions/image.fns`: helper functions for the stages
- `hooks/to-port/`: hooks of 4.x which are not ported yet

## Projects

- [velvet-os/imagebuilder](https://github.com/velvet-os/imagebuilder) builds
  the images and supports the hardware.
- [chromebook-image-builder](https://github.com/unixabg/chromebook-image-builder)
  runs it in GitHub Actions and publishes images, checksums, and manifests.
- cryptmypi downloads an image and applies a recipe.

cryptmypi uses the images unchanged and does not fork the imagebuilder.

## Stages

1. **Fetch**: download the image, join it if it comes in parts, check its
   sha256.
2. **Unpack**: copy the root and boot files to the build directory.
3. **Recipe**: run the hooks in a chroot, starting with system updates.
4. **Write**: write to a device, or to a new image if it is not encrypted.
5. **First boot**: create what must be unique on each machine.

The script runs 1 to 3 as "stage 1" and 4 as "stage 2", as in 4.x. First boot is
not implemented yet.

## Board description

A small file for each kind of base image, so that hooks do not have to guess:

| | x86 Chromebook | Raspberry Pi OS | kukui Chromebook |
|---|---|---|---|
| Architecture | x86_64 | aarch64 | aarch64 |
| Boot partition | 2, ext4 | 2, ext4 | 3, ext4 |
| Root partition | 3, btrfs | 3, ext4 | 4, btrfs |
| Boots with | grub (uefi) | firmware, cmdline.txt | chromeos kernel partition |

`/boot` is made larger than in the image if the disk has more than 20 GB, or if the
recipe has a `_BOOTSIZE`: the images are kept small, but every installed kernel needs
space there.

The values for velvet-os images come from `partition-mapping.txt` in the
imagebuilder. They could later be added to the published manifest.

Raspberry Pi OS is arranged differently: `/boot` is part of root, and the firmware
partition is mounted at `/boot/firmware`. The hook `2150-stage1-convert`
rearranges the unpacked files after stage 2 (unpack), so that the recipe and the
write stage do not need to know about it:

- The firmware partition is treated like an EFI partition and mounted at
  `/boot/efi`. `/boot/firmware` is a link to it, so the programs of Raspberry Pi
  still find it.
- `/boot` gets its own partition, which stays readable when root is encrypted.
- The dialogs at the first start are turned off, the recipe has the settings.

Only boards with `_BOARD_CONVERT` use this hook. It checks what it expects, and
stops if an image is different.

## Writing an encrypted device

1. Use the partition table of the image, with new partition ids. Create new
   filesystems for EFI and boot and copy their files.
2. Grow the root partition to the size of the device.
3. Create LUKS on it, make a new filesystem inside, and copy the root files.
4. Update crypttab, fstab, and the kernel command line. Refer to the encrypted
   partition by UUID, not by label: a USB stick and the internal drive can
   have the same labels.
5. Rebuild the initramfs and update the boot loader configuration.

ARM Chromebooks also need their kernel partition repacked after step 5. The
board chromebook_kukui does this with `vtbuild` of velvet-tools, which is part of
the image. `vtbuild` looks for a label on root first and uses it for every later
kernel, so the filesystems have no labels.

## Order of the hooks

All hooks have a number, and the numbers show the order in which they run. The
recipe hooks use 3000 to 4999: after `2200-stage1-recipe` starts the recipe and
before `5000-stage2-write`.

- `_RECIPE` in `cryptmypi.conf` says which recipe hooks to use. How they are
  listed does not matter.
- To change the order for all recipes, give the file another number. Leave gaps
  between the numbers for new hooks.
- To change the order in one recipe, use the function `recipe_hooks` instead of
  `_RECIPE`. It runs exactly as it is written.

## Rules

- **Every written device is unique.** Partitions and filesystems get new ids,
  fstab uses them, and grub is installed on the device. Copies of an image all
  have the same ids and labels, so a machine with two of them, such as an
  internal drive and a USB stick, could boot with parts of the wrong one.
- **Encryption is created on the target device.** An encrypted image that is
  copied to many machines would give all of them the same master key.
- **No secrets in the examples or in published images.** The user password is in
  the private copy of the recipe, and the build stops if there is none. The disk
  passphrase is asked for.
- **Each machine has its own ids and keys.** The machine id and the ssh host keys of
  the image are removed when it is written, also if the image was started before.
  New ones are made at the first start, or when writing if the image cannot do it.
- **Everything else is decided in the recipe, not asked.** Machines are set up for
  their owner, who gets a page which explains how to change things.
- **Hooks say what they need and what they conflict with.** For example, a
  kiosk that must restart unattended conflicts with a passphrase at boot.
- **Hooks only remove packages which the recipe lists.** The hook `packages` asks
  apt what it would do first. If something else would be removed, or the kernel
  would change, the build stops.
- **Hooks do not touch boot files directly.** They ask for a kernel option or
  an initramfs module, and the board code writes it in the right place.
- **Phone home checks the server's host key.** 4.x skips this check.

## Limits

- `/boot` is not encrypted. This protects a lost or stolen device, not one
  that was changed by someone and given back.
- Keys and wifi passwords used before unlocking are readable on `/boot`.
  Every machine needs its own phone home key, limited to its tunnel, that can
  be revoked.
- A stolen machine can still phone home. Do not unlock a machine before
  knowing where it is.
- Recipes start from a full desktop image, so small systems are larger than
  needed.

## Milestones

1. Done: x86 Chromebook, trixie, a recipe that only sets the hostname.
2. Kiosk recipe.
3. Encrypted laptop recipe, passphrase at the keyboard: tested on an HP
   Chromebook 11MK G9 EE (kukui), a Samsung Chromebook 4 (x86), and an Edugear
   Chromebook M (veyron). The nuke password is done too, with the package of
   Debian, and tested on all three.
4. Dropbear unlock on the local network over ethernet is done, and tested on
   all three. Phone home is there too, see [phone-home.md](phone-home.md), and
   tested on a Raspberry Pi 5. Each disk has its own key for it: it is on `/boot`,
   which is not encrypted, so it may only open the tunnel.
5. ARM Chromebooks: kukui and veyron (armv7l) are done. Of the veyron models,
   only the Edugear Chromebook M was tried. Nyan works too, tested by hexdump0815
   of velvet-os. Snow and peach have board files, but are not booted yet.
6. Wifi before unlock.
7. Raspberry Pi with everything 4.x can do. There is a board for Raspberry
   Pi OS, tested on a Raspberry Pi 5 with encryption, dropbear, and the nuke
   password. Other systems and some hooks of 4.x are missing. For
   those the branch `4.x` stays, also after 5.x is merged into `master`.

## Open questions

- Should images be signed? A sha256 only shows that the download is intact.
- Is a USB installer needed, for encrypting many machines without a second
  computer?
