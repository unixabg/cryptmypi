# cryptmypi 5.x (in development)

> **This branch is not ready for use.** Please use the `master` branch (4.x)
> for now. The plan for 5.x is in [docs/design-5.x.md](docs/design-5.x.md).
> Everything below still describes 4.x.
>
> Working so far: `examples/chromebook_x86_uefi-basic` writes a velvet-os image
> for x86 Chromebooks with its own hostname to a USB stick. Set `_IMAGEURL` and
> `_IMAGESHA` in its `cryptmypi.conf` first. It has to run as root on an x86_64
> Debian system, for example velvet-os itself, with `fdisk parted rsync xz-utils
> wget btrfs-progs dosfstools e2fsprogs cryptsetup`.

Assists in the full setup of [encrypted] Raspberry Pis. Able to maintain multiple setup configurations, for multiple usages, offers a multitude of modular configurations hooks providing out-of-the-box optional features for initramfs (while the system in encrypted) and the actual system (after boot).

**Note:** Only tested on:
- Host OS: Debian 10 and Kali
- Target OS: Kali, Raspberry Pi OS, and Ubuntu
- Target Hardware: Raspberry Pi 2, 3, and 4
- irc channel oftc/#cryptmypi

## How it works

A configuration profile defines 2 stages:

1. A base OS image is extracted.
2. The build is written to an SD card.

Optional configuration hooks can be set in any of the stages:
- Configurations applied on stage 1 will be available to the stage 2. Each time the script runs it will check if a stage 1 build is already present, and will ask if it should be used or if it should be rebuilt.
- Stage 2 can be executed as many times as wanted without affecting stage 1's build. Every configuration applied in stage 2 will be applied directly to the SD card.

## Capabilities

1. **FULL DISK ENCRYPTION**: Although the project can be used to set up an unencrypted RPi box, it is currently capable to set up a fully encrypted Kali, Pi OS, or Ubuntu Linux.

- unlockable remotely through dropbear's ssh;
- served through ethernet or wifi;
- exposed to the internet using reverse forwarding: sshhub.de (or custom ssh server) as a jumphost;
- bypass firewalls using IODINE;
- and a nuke password can be set;

2. **OPERATIONAL**: System optional hooks can assist in many common configurations.

- setting ondemand cpu governor to reduce battery usage;
- wireless network / adaptors can be pre-configured;
- system DNS server configuration;
- changing the root password;
- openVPN client configuration;
- ssh service, with authorized_keys;
- ssh exposure to the internet through reverse forwarding: sshhub.de as a jumphost;

## Scenarios

Example configurations are provided in the project examples directory.

Each example outlines a possible configurations scenario, from building a standard kali to building an encrypted drop box RPi for remote control.

## Installation

Clone this git repo.

## Usage

Simply:

$ `./cryptmypi.sh configuration_profile_directory`

`configuration_profile_directory` should be an existing configuration directory. Use one of the provided examples or create your own.

## Explore stage2
You can decrypt, mount and chroot an SD card by using the `explore` pre-configuration:

$ `./cryptmypi.sh examples/explore configuration_profile_directory`

There is an actual `explore` directory that contains a customized configuration profile. This profile overwrites the default stage1 and stage2 hooks so that no formatting, partitioning, etc. is done. It reads another configuration profile and mounts a block device accordingly.

Additionally, you can use this "hack" configuration for more than chrooting to bash. You may update existing systems by copying the `examples/explore` directory and changing `stage2_optional_hooks` to execute optional hooks or other commands.
