_:

{
  flake.modules.nixos."waydroid" =
    { config, lib, ... }:

    let
      cfg = config.my.services.waydroid;
    in
    {
      options.my.services.waydroid = {
        enable = lib.mkEnableOption "Waydroid, a container-based Android environment";
      };

      config = lib.mkIf cfg.enable {
        virtualisation.waydroid.enable = true;
      };
    };
}
