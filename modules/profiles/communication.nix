{ lib, ... }:

import ../../lib/mkProfile.nix { inherit lib; } {
  name = "communication";

  system.my.nixpkgs.permittedInsecurePackages = [ "keybase-gui-6.6.3" ];

  nixos.services.kbfs.enable = true;

  home =
    { lib, pkgs, ... }:

    {
      home.packages =
        with pkgs;
        lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          beeper
          element-desktop
          halloy
          keybase-gui
          mattermost-desktop
          signal-desktop
          simplex-chat-desktop
          slack
          sunbird
          telegram-desktop
          thunderbird
        ];
    };
}
