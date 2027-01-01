_: {
  flake.modules.nixos.sunshine =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.services.sunshine;
      steam = lib.getExe config.programs.steam.package;
      setsid = lib.getExe' pkgs.util-linux "setsid";
    in
    {
      options.my.services.sunshine.enable = lib.mkEnableOption "Sunshine game streaming with NVENC";

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = config.my.devices.nvidia.enable;
            message = "my.services.sunshine encodes with NVENC and requires my.devices.nvidia.enable.";
          }
        ];

        services.sunshine = {
          enable = true;
          package = pkgs.sunshine.override { cudaSupport = true; };
          openFirewall = true;

          settings = {
            # Niri and Hyprland implement wlr-screencopy, so the binary does not
            # need the CAP_SYS_ADMIN wrapper that KMS capture requires.
            capture = "wlr";
            encoder = "nvenc";
            # The first visitor sets the admin password. Reach the UI over SSH.
            origin_web_ui_allowed = "pc";
          };

          applications.apps = [
            {
              name = "Desktop";
              image-path = "desktop.png";
            }
          ]
          ++ lib.optional config.programs.steam.enable {
            name = "Steam Big Picture";
            image-path = "steam.png";
            detached = [ "${setsid} ${steam} steam://open/bigpicture" ];
            prep-cmd = [
              {
                do = "";
                undo = "${setsid} ${steam} steam://close/bigpicture";
              }
            ];
          };
        };
      };
    };
}
