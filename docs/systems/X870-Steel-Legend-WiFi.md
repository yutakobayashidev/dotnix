# X870 Steel Legend WiFi (NixOS) Installation Guide

This host dual-boots Windows and NixOS with the same layout as [ThinkPad-X1-Carbon-Gen13](ThinkPad-X1-Carbon-Gen13.md): an EFI System Partition (ESP), a dedicated LUKS partition, Btrfs subvolumes, and impermanence. Disko does not manage the GPT partition table for this host.

For NixOS inside Windows, see [X870-Steel-Legend-WiFi-WSL](X870-Steel-Legend-WiFi-WSL.md).

## Before You Start

- Back up important Windows data.
- Save the BitLocker recovery key if `manage-bde -status` reports protection on any drive, then suspend protection before changing firmware settings.
- Prepare the [custom NixOS installer ISO](../installer-iso.md) on a USB drive.
- Choose a strong LUKS passphrase.
- Keep UM790-Pro available. It can decrypt `secrets/default.yaml` and is used to push configuration changes.

> [!WARNING]
> Disko runs `luksFormat` on the NixOS partition whenever it is not already LUKS. It does not check for an existing filesystem, and `destroy = false` does not prevent this. A PARTUUID that points at a Windows partition destroys that partition.

## 1. Prepare Partitions in Windows

Turn off Fast Startup from an administrator PowerShell session. It leaves NTFS volumes in a hibernated state, which is unsafe to write to from NixOS:

```powershell
powercfg /h off
```

List the disks and partitions:

```powershell
Get-Disk | Format-Table Number, FriendlyName, SerialNumber, PartitionStyle, Size
Get-Partition |
  Select-Object DiskNumber, PartitionNumber, DriveLetter, Type, GptType, Guid,
    @{Name="SizeMiB"; Expression={[math]::Round($_.Size / 1MB)}} |
  Format-Table -AutoSize
```

Use Disk Management to shrink a Windows volume, or choose unallocated space on another GPT disk.

Then choose the ESP by the size of the existing Windows ESP:

- **500 MiB or larger**: share it, as on the ThinkPad.
- **Smaller**: create a separate 1 GiB ESP for NixOS. Windows Setup commonly creates a 100 MiB ESP, which is too small to rely on for several NixOS kernels and initrds.

To create the separate ESP, replace `<N>` with the disk that has the unallocated space. Do not run `clean` or `format`:

```text
diskpart
list disk
select disk <N>
create partition efi size=1024
exit
```

If Windows cannot shrink the volume far enough, run `chkdsk C: /f`, restart twice, and try again. If it still cannot, shrink NTFS with `ntfsresize` from the installer: run it with `--no-action` first, shrink the filesystem, and only then shrink the partition with `sfdisk`. Never make the partition smaller than the filesystem.

Create the NixOS partition in the remaining space with Disk Management. Select **Do not format this volume** and do not assign a drive letter.

Run the `Get-Partition` command again and record the `Guid` of the ESP to use and of the NixOS partition. Use `Guid`, not `GptType`.

## 2. Set the PARTUUIDs

`systems/nixos/X870-Steel-Legend-WiFi/disko.nix` contains the PARTUUIDs of the current disk. If the partitions were recreated, replace both on UM790-Pro, using lowercase GUIDs without braces. Commit and push the change.

```nix
espPart = "/dev/disk/by-partuuid/<ESP_PARTUUID>";
nixosPart = "/dev/disk/by-partuuid/<NIXOS_PARTUUID>";
```

## 3. Boot the Installer

Disable Secure Boot in UEFI, then boot the installer USB in UEFI mode. Wired networking uses DHCP. For Wi-Fi:

```sh
nmcli device wifi connect <SSID> --ask
```

Optionally run `passwd` and continue from another machine with `ssh root@<IP>`.

```sh
git clone https://github.com/yutakobayashidev/dotnix.git
cd dotnix
```

Verify that both paths resolve to the intended partitions:

```sh
DISKO=systems/nixos/X870-Steel-Legend-WiFi/disko.nix
grep -o '/dev/disk/by-partuuid/[^"]*' "$DISKO" | xargs -n1 readlink -f
lsblk -o NAME,SIZE,MODEL,FSTYPE,PARTTYPENAME,PARTUUID
```

Continue only if all of these hold:

- The first path is the ESP. `FSTYPE` is `vfat` for the shared ESP, or empty for the new one.
- The second path is the NixOS partition. Its size matches and its `FSTYPE` is empty.

## 4. Create the LUKS Password File

`/tmp/luks-password` is an explicit exception to the repository's secret-storage rule. It exists only in the installer environment.

```sh
read -r -s -p "Enter LUKS passphrase: " LUKS_PASS
(umask 077; printf '%s' "$LUKS_PASS" > /tmp/luks-password)
unset LUKS_PASS
```

## 5. Format and Mount

Run only `format,mount`. Do not add `destroy`.

```sh
disko --mode format,mount ./systems/nixos/X870-Steel-Legend-WiFi/disko.nix
findmnt -R /mnt
cryptsetup status cryptroot
```

Disko keeps an ESP that already has a filesystem and formats a blank one as FAT. Confirm that `/mnt`, `/mnt/boot`, `/mnt/home`, `/mnt/nix`, `/mnt/persist`, and `/mnt/var/log` are mounted.

## 6. Register the SOPS Identity

Generate the SSH host key in its final location and print its age recipient:

```sh
install -d -m 700 /mnt/persist/etc/ssh
ssh-keygen -t ed25519 -N "" -f /mnt/persist/etc/ssh/ssh_host_ed25519_key
ssh-to-age < /mnt/persist/etc/ssh/ssh_host_ed25519_key.pub
```

On UM790-Pro:

1. Add the `age1...` value to `keys` in `.sops.yaml` as `&x870-system`.
2. Add `*x870-system` to the `^secrets/.*$` creation rule.
3. Run `sops updatekeys secrets/default.yaml`.
4. Commit and push `.sops.yaml` and `secrets/default.yaml`.

Back on the installer, pull the change and verify decryption without writing plaintext:

```sh
git pull
SOPS_AGE_KEY_CMD='ssh-to-age -private-key -i /mnt/persist/etc/ssh/ssh_host_ed25519_key' \
  sops --decrypt secrets/default.yaml >/dev/null && echo OK
```

## 7. Install NixOS

The initial configuration uses systemd-boot and leaves Lanzaboote disabled. `accept-flake-config` enables the binary caches declared in `flake.nix`, including the one for the CachyOS kernel.

```sh
ulimit -n 65536
nixos-install \
  --flake .#X870-Steel-Legend-WiFi \
  --no-root-passwd \
  --option accept-flake-config true
```

The login password is declared in `systems/nixos/common.nix`.

Remove the password file and reboot:

```sh
rm /tmp/luks-password
swapoff /mnt/.swapvol/swapfile 2>/dev/null || true
umount -R /mnt
reboot
```

Confirm that both NixOS and Windows boot. systemd-boot lists Windows only when they share an ESP. With a separate ESP, select Windows Boot Manager from the UEFI boot menu.

If `tailscaled-autoconnect` fails with `API key does not exist`, the enrollment key in SOPS has expired. Enroll the node through the browser instead:

```sh
sudo tailscale up --ssh
```

[Tailnet Lock](../tailnet-lock.md) then blocks a new node until a signing node approves it. Run `tailscale lock status` on the X870 and execute the `tailscale lock sign` command it prints on UM790-Pro with `sudo`.

## 8. Enable Secure Boot After the First Boot

Start only after both systems boot with Secure Boot disabled. Suspend BitLocker first if it is enabled.

1. Create the signing keys on NixOS. `/var/lib` is persistent:

   ```sh
   sudo sh -c 'umask 077; nix shell nixpkgs#sbctl -c sbctl create-keys'
   ```

   Back up `/var/lib/sbctl` to an encrypted external volume.

2. Set `ext.security.secureboot.enable = true;` in `systems/nixos/X870-Steel-Legend-WiFi/default.nix`, then apply and verify:

   ```sh
   sudo nixos-rebuild switch --flake .#X870-Steel-Legend-WiFi
   sudo sbctl verify
   ```

3. In the UEFI Secure Boot settings, put the firmware into Setup Mode by removing the Platform Key (PK). Keep the Forbidden Signature Database (`dbx`). Menu names depend on the firmware version.

4. Boot NixOS and enroll the keys. Keep `--microsoft`: Windows and the graphics card's firmware depend on Microsoft's signatures.

   ```sh
   sudo sbctl status
   sudo sbctl enroll-keys --microsoft
   ```

   If the EFI variables are reported as immutable, follow the [ThinkPad instructions](ThinkPad-X1-Carbon-Gen13.md#7-enable-secure-boot-after-the-first-boot).

5. Enable Secure Boot in UEFI, then verify both systems. Use `bootctl status` and `sudo sbctl status` on NixOS, and `Confirm-SecureBootUEFI` in an administrator PowerShell session on Windows. Resume BitLocker if it was suspended.

## Maintenance

The root filesystem is reset on every boot. See [Impermanence](ThinkPad-X1-Carbon-Gen13.md#impermanence) for the persistent paths.

Use only disko's `mount` mode on an existing installation. Do not run `format` again unless reinstalling.
