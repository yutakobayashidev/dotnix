_:

let
  # Dedicated ESP: the Windows ESP is only 100 MiB.
  espPart = "/dev/disk/by-partuuid/a4a1f1b6-8ad7-4217-9dd9-0bb32cad94ea";
  nixosPart = "/dev/disk/by-partuuid/acc2b296-0218-40f2-abe7-b6395bffbf22";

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
