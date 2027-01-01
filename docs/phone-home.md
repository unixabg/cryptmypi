# Phone home

An encrypted machine asks for its passphrase at every start. With phone home it
calls your own server first (jump host), and you can type the passphrase through
that server, from anywhere:

```
you  ->  jump host  <-  the machine, waiting for its passphrase
```

The machine makes the connection, so its router needs no changes. It hangs up once
the disk is unlocked. This is not for remote support of a running system.

Tested on a Raspberry Pi 5, with a server at Google Cloud. Not tested on the
Chromebooks yet.

You need:

- a server with Debian, a public address, and a user with `sudo`. A small rented
  one is enough. Your own ssh key has to work there, see
  [Google Cloud](#google-cloud) if it does not stay.
- an address for it which stays the same: a fixed one, or better a DNS name. Every
  machine has it on its disk. At some providers the address changes when the server
  is stopped and started.
- a network cable at the machine. It does not work over wifi.

## 1. Set up the server, once

Log in to the server and paste this. It adds a user `tunnel`, which cannot log in or
run commands, and can only open the ports which are listed for its keys:

```
sudo adduser --system --group --home /nonexistent --no-create-home --shell /usr/sbin/nologin tunnel
sudo touch /etc/ssh/tunnel_keys
sudo tee /etc/ssh/sshd_config.d/tunnel.conf << 'END'
Match User tunnel
    AuthenticationMethods publickey
    AuthorizedKeysFile /etc/ssh/tunnel_keys
    AllowTcpForwarding remote
    GatewayPorts no
    AllowStreamLocalForwarding no
    PermitTTY no
    ForceCommand /usr/sbin/nologin
    ClientAliveInterval 30
    ClientAliveCountMax 3
END
sudo sshd -t && sudo systemctl reload ssh
```

If `sshd -t` shows an error, nothing was changed yet: fix it first. Stay logged in
until you have tried that a second login still works.

Show the host key of the server, it is needed in the recipe:

```
cat /etc/ssh/ssh_host_ed25519_key.pub
```

## 2. Set up the recipe, for each machine

Set up [unlocking over the network](../README.md#unlock-over-the-network) first. Then:

```
export _PHONEHOME_SERVER="jump.example.org"
export _PHONEHOME_HOSTKEY="ssh-ed25519 AAAA..."
export _PHONEHOME_PORT="22001"
export _RECIPE="hostname locale user ssh packages encrypt dropbear phonehome"
```

**Every machine needs its own port**, and its own copy of the recipe. Write a list of
which port belongs to which machine.

## 3. Write the disk, and add its key to the server

Every disk gets a new key when it is written. cryptmypi shows the two commands which
add it to the server. `ADMIN` is your own user there, not `tunnel`:

```
scp -P 22 personal/NAME/phonehome_authorized_key ADMIN@jump.example.org:
ssh -t -p 22 ADMIN@jump.example.org 'cat phonehome_authorized_key | sudo tee -a /etc/ssh/tunnel_keys'
```

It also shows the one which unlocks the machine. `-i` is for the unlock key, and not
used for the login to the server:

```
ssh -J ADMIN@jump.example.org:22 -i ~/.ssh/unlock -p 22001 -o HostKeyAlias=NAME-unlock -o UserKnownHostsFile=personal/NAME/unlock_known_hosts root@localhost
```

If the disk was written before, also delete its old line in `/etc/ssh/tunnel_keys`.

It may take a minute after the start until the machine has called. If it cannot reach
the server, it tries again every 15 seconds. The keyboard and unlocking on the local
network work as before.

## If it does not work

The machine only calls while it waits for its passphrase. Let it wait, and look at the
server:

```
sudo ss -tlnp | grep 22001
sudo journalctl -u ssh -n 30 --no-pager
```

The first command shows a line if the machine is connected. In the log, look for the
public address of the network where the machine is:

| Log | Reason |
| --- | --- |
| `Accepted publickey for tunnel` | It is connected. |
| `Connection closed by authenticating user tunnel` | Its key is not in `/etc/ssh/tunnel_keys`. Every written disk has a new one. |
| `Connection closed by` or `reset by`, without `tunnel` | The host key of the server is not the one in the recipe. |
| Nothing | No cable, the wrong address, or a firewall. |

Other addresses in the log are strangers who try every server on the internet.

Then unlock the machine another way, and look at `/run/cryptmypi-phonehome.log`. It
has the messages of the last call.

## If the address of the server changes

The machines keep calling the old one. Unlocking at the keyboard and on the local
network still works. Save the data of the machine first, because writing erases the
disk. Then change `_PHONEHOME_SERVER` in the recipe, build and write it again with
`--rebuild`, and add the new key to the server.

With a DNS name you only change the address of the name, and nothing on the machines.

## Google Cloud

- Google manages `~/.ssh/authorized_keys` on the server, and may remove a key which
  you add there. Add it in the console instead: edit the VM, and add it below "SSH
  Keys". The line has to end with the name of your user on the server.
- The public address of the VM may change when it is stopped and started. Reserve a
  static one, or use a DNS name. Look at the prices first.

## Good to know

- **If a machine is lost or stolen, delete its line in `/etc/ssh/tunnel_keys`, and do
  not unlock it.** It still calls, wherever it is. The key is on `/boot`, which is not
  encrypted, but it can only open the one port. To end a call which is open right now:
  `sudo pkill -u tunnel`
- The server cannot read the passphrase, and `unlock_known_hosts` shows if something
  else than your machine answers. But somebody who has had the machine in their hands
  can copy its host key, or change what asks for the passphrase.
- The machine only talks to the server with the host key in the recipe. If the server
  gets a new one, change `/etc/cryptmypi-phonehome/.ssh/known_hosts` on every machine
  first, and run `sudo update-initramfs -u -k all`. On ARM Chromebooks leave out
  `-k all`, there it would do nothing.
- To see which machines are waiting: `sudo ss -tlnp | grep sshd`
- To turn it off, delete the line on the server. To remove it from the machine:

  ```
  sudo rm -r /etc/cryptmypi-phonehome /etc/initramfs-tools/hooks/cryptmypi-phonehome
  sudo rm /etc/initramfs-tools/scripts/*/cryptmypi-phonehome
  sudo update-initramfs -u -k all
  ```

  On ARM Chromebooks the last one is `sudo update-initramfs -u`.
