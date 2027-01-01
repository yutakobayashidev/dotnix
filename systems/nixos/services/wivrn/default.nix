{ pkgs, ... }:

{
  services.wivrn = {
    enable = true;
    openFirewall = true;
    autoStart = true;
    steam.importOXRRuntimes = true;
    package = pkgs.wivrn.override { cudaSupport = true; };
    config = {
      enable = true;
      # Show the desktop inside the headset as soon as it connects.
      json.application = [ pkgs.wayvr ];
    };
  };
}
