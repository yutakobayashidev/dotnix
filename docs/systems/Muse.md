# Muse VM

Muse is Meta's personal agent. It works in its own Ubuntu VM, where this
repository provides Nix and a headless Home Manager configuration,
`homeConfigurations.muse`. The approach follows
[ncaq's write-up](https://www.ncaq.net/2026/12/16/18/07/29/) and
[dotfiles](https://github.com/ncaq/dotfiles).

## Install

The configuration must be in the binary cache first: the `home-muse` check in
the "CI: Nix build" workflow has to pass on `main`. The VM cannot compile the
patched Nix by itself.

Then ask Muse to run:

```sh
git clone https://github.com/yutakobayashidev/dotnix.git ~/ghq/github.com/yutakobayashidev/dotnix
~/ghq/github.com/yutakobayashidev/dotnix/homes/muse/install.sh
```

Give Muse this standing instruction, because replacing the VM removes `/nix`
and the command links:

> If `nix` is not available, run
> `~/ghq/github.com/yutakobayashidev/dotnix/homes/muse/install.sh`.

To update, pull the repository and run `install.sh` again.

## How it works

- Only `/home/hatch` persists, so the store is in `~/nix` and `/nix` is a
  symlink to it. Store paths stay below `/nix/store`, which keeps the binary
  caches usable.
- The runtime adds extended attributes to files shortly after they are created.
  Stock Nix can then fail with `ERANGE` while adding a path, so the
  configuration uses a [patched Nix](../../homes/muse/nix-xattr-retry/package.nix).
- The first run starts the official Nix on the `/var/tmp` tmpfs in bubblewrap,
  fetches the patched Nix, and copies it to `~/nix`.
- The agent's shell reads no startup files. `install.sh` links every command of
  the profile into `/usr/local/bin` and keeps the files that already exist there.
- The VM holds no keys. Nothing in this configuration uses sops, commit signing,
  or Atuin sync.

Nix settings are in [`homes/muse/nix.conf`](../../homes/muse/nix.conf).

## Writes fail with `Operation not permitted`

The runtime sometimes rejects writes after a large amount of data has been
written. The cause is not known. Run `install.sh` again: it continues from the
paths it already has. If Nix fails right at startup, wait until the VM has been
replaced.

## Uninstall

```sh
find /usr/local/bin -lname "$HOME/.nix-profile/bin/*" -delete
rm /nix
chmod -R u+w ~/nix && rm -rf ~/nix
```
