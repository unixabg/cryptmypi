# Hooks from 4.x which still have to be ported to 5.x

These hooks are not used. They are kept here because they hold most of what
cryptmypi can do: unlocking with dropbear, phone home, wifi before unlocking, the
nuke password, and system settings. Working versions for the
Raspberry Pi are in the `master` branch.

To port a hook:

1. Move it to `hooks/` and name it `NNNN-recipe-<name>.hook`. The number decides
   when it runs, see [docs/design-5.x.md](../../docs/design-5.x.md).
2. Replace what only works on a Raspberry Pi, such as `cmdline.txt`,
   `config.txt`, `/dev/mmcblk0p2`, and the Broadcom wifi firmware.
3. Follow the rules in [docs/design-5.x.md](../../docs/design-5.x.md), for
   example no shared keys or default passwords.
4. Test it, and use it in a recipe in `examples/`.

`ssh.fns`, `files.fns`, and `usb-unlock.pseudocode` are helpers and notes for
these hooks.
