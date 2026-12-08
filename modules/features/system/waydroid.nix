_:

{
  flake.modules.nixos."waydroid" =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      cfg = config.my.services.waydroid;
    in
    {
      options.my.services.waydroid = {
        enable = lib.mkEnableOption "Waydroid, a container-based Android environment";
      };

      config = lib.mkIf cfg.enable {
        virtualisation.waydroid = {
          enable = true;
          # Kernel 6.18+ ships nf_tables only; the legacy ip_tables module is absent,
          # so waydroid-net.sh must use the nft backend instead of legacy iptables.
          package = lib.mkDefault pkgs.waydroid-nftables;
        };
      };
    };
}
