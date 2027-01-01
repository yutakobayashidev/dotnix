_:

let
  # Replace both placeholders with the PARTUUIDs read on the target machine.
  # Until then disko fails because the devices do not exist.
  espPart = "/dev/disk/by-partuuid/REPLACE-WITH-ESP-PARTUUID";
  nixosPart = "/dev/disk/by-partuuid/REPLACE-WITH-NIXOS-PARTUUID";

  btrfsMountOptions = [
    "compress=zstd:1"
    "noatime"
  ];
in
{
  disko.devices.disk = {
    esp = {
      type = "disk";
      device = espPart;
      destroy = false;

      content = {
        type = "filesystem";
        format = "vfat";
        mountpoint = "/boot";
        mountOptions = [ "umask=0077" ];
      };
    };

    nixos = {
      type = "disk";
      device = nixosPart;
      destroy = false;

      content = {
        type = "luks";
        name = "cryptroot";
        passwordFile = "/tmp/luks-password";
        settings.allowDiscards = true;

        content = {
          type = "btrfs";
          extraArgs = [
            "-f"
            "-L"
            "nixos"
          ];
          subvolumes = {
            "@root" = {
              mountpoint = "/";
              mountOptions = btrfsMountOptions;
            };
            "@home" = {
              mountpoint = "/home";
              mountOptions = btrfsMountOptions;
            };
            "@nix" = {
              mountpoint = "/nix";
              mountOptions = btrfsMountOptions;
            };
            "@persist" = {
              mountpoint = "/persist";
              mountOptions = btrfsMountOptions;
            };
            "@log" = {
              mountpoint = "/var/log";
              mountOptions = btrfsMountOptions;
            };
            "@swap" = {
              mountpoint = "/.swapvol";
              swap.swapfile.size = "32G";
            };
          };
        };
      };
    };
  };
}
