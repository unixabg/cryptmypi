# cryptmypi 5.x (beta)

Takes a prebuilt Linux image, changes it with a recipe, and writes it to a disk
or USB stick which boots straight into the result. Made for giving old
Chromebooks a second life.

> **Coming from cryptmypi 4.x?** It stays available on the branch
> [`4.x`](https://github.com/unixabg/cryptmypi/tree/4.x):
>
> ```
> git checkout 4.x
> ```
>
> Configs for 4.x do not work with 5.x. An encrypted Raspberry Pi 5 works with 5.x,
> see [Raspberry Pi OS](#raspberry-pi-os). Other systems for the Pi, such as Kali,
> and some of the hooks are only in 4.x. Its examples use images from 2022.

## Why Chromebooks?

Every Chromebook has a date when Google stops updating it. The hardware often
still works well after that, but without security updates it gets harder to use
safely, and many are thrown away or sold for very little.

[velvet-os](https://github.com/velvet-os/imagebuilder) runs a regular Debian
system on many of them, so they can get updates again. On ARM Chromebooks the
kernel has to be [updated by hand](#updates). cryptmypi sets one up for its next
owner: a user, SSH, disk encryption, and unlocking over the network, all from
one config file.

A Chromebook is also a complete computer: screen, keyboard, touchpad, battery,
storage, and Wi-Fi in one piece. A used one often costs a lot less than a
Raspberry Pi once you add all of that to the Pi.

cryptmypi began with encrypted Raspberry Pis, and still supports them while adding
support for Chromebooks. The goal is the same for both: small, affordable
computers, set up the same way every time.

## Boards

| Board | Computers | Status |
|---|---|---|
| `chromebook_x86_uefi` | x86 Chromebooks with UEFI firmware | works, tested on a Samsung Chromebook 4 |
| `chromebook_kukui` | ARM Chromebooks with MediaTek MT8183 | works, tested on an HP Chromebook 11MK G9 EE |
| `chromebook_veyron` | ARM Chromebooks with Rockchip RK3288 | works, tested on an Edugear Chromebook M, other models not tried yet, see [below](#veyron) |
| `chromebook_nyan` | ARM Chromebooks with NVIDIA Tegra K1 | works, tested by hexdump0815 of velvet-os, see [below](#nyan-snow-and-peach) |
| `chromebook_snow` | Samsung Chromebook XE303C12 | untested, see [below](#nyan-snow-and-peach) |
| `chromebook_peach` | Samsung Chromebook 2 (XE503C12, XE503C32) | untested, see [below](#nyan-snow-and-peach) |
| `raspberry_pi_os` | Raspberry Pi 5 and 4 | works, tested on a Raspberry Pi 5, see [below](#raspberry-pi-os) |

The images for Chromebooks come from
[velvet-os](https://github.com/velvet-os/imagebuilder), and those for the Pi from
[Raspberry Pi](https://www.raspberrypi.com/software/operating-systems/).
Test images for Chromebooks are published by
[chromebook-image-builder](https://github.com/unixabg/chromebook-image-builder).

## Usage

You need a Debian based system with the same architecture as the board, for
example a Chromebook running velvet-os, about 15 GB of free space, and:

```
sudo apt install fdisk parted rsync xz-utils wget btrfs-progs dosfstools e2fsprogs cryptsetup
```

1. Copy an example. `personal/` is ignored by git:

   ```
   mkdir -p personal
   cp -r examples/chromebook_x86_uefi-basic personal/basic
   ```

2. Set `_IMAGEURL`, `_IMAGESHA`, `_HOSTNAME`, `_USERNAME`, and `_USERPASSWD` in
   `personal/basic/cryptmypi.conf`.

3. Find the name of the target disk with `lsblk` and write to it.
   **Everything on it is overwritten.**

   ```
   sudo ./cryptmypi.sh --device /dev/sdX personal/basic
   ```

   With a name ending in `.img` it creates an image file instead.

The unpacked image stays in `personal/basic/build`. Answer `n` to "Rebuild?" to
write it to another disk.

### Veyron

- **Set `_MODEL`.** The models need different boot loaders, and with the wrong
  one the screen stays dark. The examples list them.
- They do not boot from USB, only from an SD card or the internal drive.
- To write to the internal drive, start the Chromebook from an SD card with
  velvet-os and run cryptmypi there. For the boot loader of that card see
  [chromebook-image-builder](https://github.com/unixabg/chromebook-image-builder#boot-loader-for-veyron).
- If there is Linux on the internal drive, the boot loader starts that one, also
  after ctrl-u. To start the SD card, press space during the countdown and type
  `run bootcmd_mmc1`. **Keep such a card**, it is the way back in.
- Check with `findmnt /` which one is running before you write to the other.

### Nyan, snow, and peach

They work like veyron. Nyan is tested with the model `big-fhd-4g`, encrypted on the
internal drive. Nobody has booted snow and peach with cryptmypi yet.

- **Set `_MODEL`**, the examples list the models.
- Try an SD card first. Snow, peach, and the nyan blaze do not boot from USB, and
  according to velvet-os they do not like every SD card. Older and smaller ones
  seem to work better.
- For images see the releases of
  [velvet-os](https://github.com/velvet-os/imagebuilder/releases). An image you
  built yourself works too: set `_IMAGEURL` to the file, for example
  `"~/images/nyan.img.xz"`.

### Raspberry Pi OS

This uses the official 64-bit image of Raspberry Pi OS Lite. Both examples are
tested on a Raspberry Pi 5, the encrypted one with unlocking at the keyboard, over
the network, and with the nuke password.

- **Raspberry Pi 4:** the same card should start one too, but nobody has tried it.
  Encryption is slower there. It uses AES, and unlike the Raspberry Pi 5 its
  processor has no hardware for that.
- **The example names one image and its checksum.** cryptmypi rearranges the
  files of the image before it applies the recipe, and stops if they are not where
  it expects them. So try a newer image before you count on it.
- The image has a British keyboard, so the example sets `_KEYBOARD="us"`.
- There is no desktop. Start with a network cable: Wi-Fi stays off until a country
  is set with `sudo raspi-config`.
- A small 7" display stayed blue until the system was running, so the prompt for
  the passphrase could not be seen on it. Another monitor worked. Unlocking over
  the network works without any display.
- With encryption only root can read `/boot/firmware`: use `sudo` to look at
  `config.txt`.
- The settings which Raspberry Pi Imager offers do nothing here, the recipe has
  them instead.
- Raspberry Pi updates the kernel, and `apt` installs it, see [Updates](#updates).

### Parrot

The image of [Parrot](https://parrotsec.org/) for the Raspberry Pi is made with the
same tool, so it uses the same board, and the notes above are also true for it. The
example `raspberry_pi_parrot-encrypted` uses the Core edition, without a desktop. It
is tested on a Raspberry Pi 5: unlocking at the keyboard, unlocking over the network,
and the nuke password.

## Language, time zone, and keyboard

```
export _LOCALE="en_US.UTF-8"
export _TIMEZONE="America/Chicago"
export _KEYBOARD="us"
```

All three are optional. What is empty or missing stays as it is in the image: no
language is chosen there, the clock shows UTC, and the keyboard is US.
Raspberry Pi OS and Parrot are British instead.

This needs the hook `locale` in `_RECIPE`. The examples have it, add it to
recipes you copied from older ones.

- **With encryption the passphrase is typed with this keyboard too.** But when you
  choose it, it is typed with the keyboard of the machine you build on. If they
  are different, use only keys which are the same on both.
- Some programs need a package for other languages, for example
  `_PKGSINSTALL="firefox-esr-l10n-de"`.

## Extra packages

To add programs, list them in `_PKGSINSTALL`. To remove some, list them in
`_PKGSPURGE`:

```
export _PKGSINSTALL="vlc gimp"
export _PKGSPURGE=""
```

This needs the hook `packages` in `_RECIPE`. The examples have it, add it to
recipes you copied from older ones.

- The names are the ones of the distribution in the image, not of the machine you
  build on. If one is wrong, the build stops before it changes any packages.
- It never removes anything you did not list. If a package cannot be installed
  or removed without that, the build stops and shows what else would go.
- It does not change the kernel, see [Updates](#updates).
- Without encryption, packages which add something to the initramfs, such as a
  boot screen, only take effect after `sudo update-initramfs -u`.
- Before writing, cryptmypi checks that everything fits on the disk.

## Encryption

The examples ending in `-encrypted` encrypt the root partition with LUKS2. You
choose the passphrase when the disk is written, and type it at every start.

- **There is no way to get the data back without the passphrase.**
- It protects a lost or stolen machine which is switched off. It does not protect
  a running one, or one which somebody changed and gave back: `/boot` is not
  encrypted.
- An encrypted system can only be written to a disk, not to an image file. All
  copies of the file would have the same encryption key.
- To change the passphrase later: `cryptmypi-passphrase`

### Nuke password

A nuke password erases the keys of the disk when it is typed instead of the
passphrase. It looks like a wrong passphrase, but the data is gone. To use it,
set `_LUKSNUKEPASSWD` and add `nuke` to `_RECIPE`.

- **It does not ask first.** Only use it for somebody who wants it and knows
  what it does. Keep backups somewhere else.
- It only works at the prompt of this machine. It does nothing if somebody takes
  out the disk or starts another system, or has already copied the disk.
- Flash memory can keep old copies of what was erased. Somebody who also knows
  the passphrase and has a laboratory may still find the keys.
- A scrambled form of it is on `/boot`, where it can be read and guessed. Do not
  use anything which is similar to another password.
- To change or remove it later: `cryptmypi-nuke` and `cryptmypi-nuke --remove`

### Unlock over the network

With the hook `dropbear` the disk passphrase can also be typed from another
computer when the machine starts. For now this needs a network cable, and on a
Chromebook also a USB network adapter.

Make a key only for this, set `_UNLOCK_PUBKEY` to the `.pub` file, and add
`dropbear` to `_RECIPE`:

```
ssh-keygen -t ed25519 -f ~/.ssh/unlock
```

After writing, cryptmypi shows the command to connect. It looks like this:

```
ssh -i ~/.ssh/unlock -p 2222 -o HostKeyAlias=NAME-unlock -o UserKnownHostsFile=personal/NAME/unlock_known_hosts root@ADDRESS
```

- The address comes from the router (DHCP), look it up there.
- The key can only type the passphrase. The passphrase is still needed, and the
  keyboard works as before.
- Each disk gets its own host key. `unlock_known_hosts` has the public half of
  the last disk that was written, so ssh can tell if another machine answers.
- `/boot` is not encrypted. Somebody who has had the machine in their hands can
  copy its host key, or change what asks for the passphrase. If you are not sure
  about that, do not unlock it over the network.
- It asks again after a mistake, as often as needed.
- The nuke password works here too, and also **does not ask first**.

### Phone home

With the hook `phonehome` the machine calls your own server when it starts, and you
can type the disk passphrase through it, from anywhere. The network where the
machine is needs no changes. It has to be connected with a cable. How to set up the
server and the recipe: [docs/phone-home.md](docs/phone-home.md)

## Updates

`sudo apt update && sudo apt full-upgrade` updates the programs on every board.
The kernel is different:

- **x86 Chromebooks and Raspberry Pi OS:** apt updates the kernel too.
- **ARM Chromebooks:** apt does **not** update the kernel, so security fixes in
  the kernel only arrive when somebody installs a new one. The images have
  kernels built by velvet-os, not the ones of Debian. How to install one is
  [described by velvet-os](https://velvet-os.github.io/chromebooks/kernel/installing-a-newer-kernel.html),
  and [chromebook-kernel-builder](https://github.com/unixabg/chromebook-kernel-builder/releases)
  publishes newer ones.

Tell people about this when you give them an ARM Chromebook. It is also in
`handover.txt`.

## Giving a machine to somebody

Make a copy of the recipe for each person, with their own user name and
password. After the disk is written there is a `handover.txt` next to
`cryptmypi.conf`: one page with the name, the password, and how to change the
passwords, turn ssh on or off, and install updates. The disk passphrase is a line to fill in by
hand, because it is not stored. To have it printed there too, set
`_HANDOVER_PASSPHRASE="yes"`.

```
sudo lp personal/smith/handover.txt
sudo rm personal/smith/handover.txt
```

The password is also in `cryptmypi.conf` and in `build/`. Delete the copy of the
recipe once you do not need it anymore.

## How it works

- `boards/` has the facts about the hardware: partitions, filesystems, and how
  it boots.
- `examples/` has the recipes. A recipe names a board and an image, and lists
  the hooks to run in the unpacked image.
- `hooks/NNNN-recipe-<name>.hook` are the hooks for recipes: `hostname`, `locale`,
  `user`, `ssh`, `packages`, `encrypt`, `nuke`, `dropbear`, and `phonehome`. They
  run in the order of their numbers.
- `hooks/to-port/` has the hooks of 4.x which are still to be moved to 5.x.

The plan is in [docs/design-5.x.md](docs/design-5.x.md).

## Contact

irc channel oftc/#cryptmypi
