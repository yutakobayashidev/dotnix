{ lib, ... }:

import ../../lib/mkProfile.nix { inherit lib; } {
  name = "desktop";

  nixos = {
    services.gnome.at-spi2-core.enable = lib.mkDefault true;
    my = {
      programs = {
        handy.enable = lib.mkDefault true;
        skydive-niri.enable = lib.mkDefault true;
      };
      services.tailscale.configureResolver = lib.mkDefault true;
    };
  };

  home =
    { lib, pkgs, ... }:
    {
      my.programs = {
        chatgpt.enable = lib.mkDefault true;
        claude-desktop.enable = lib.mkDefault true;
        handy.enable = lib.mkDefault true;
        herdr-app.enable = lib.mkDefault pkgs.stdenv.hostPlatform.isLinux;
        hermes-desktop.enable = lib.mkDefault true;
        t3code-desktop.enable = lib.mkDefault true;
        wayluse.enable = lib.mkDefault pkgs.stdenv.hostPlatform.isLinux;
      };

      home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux (
        with pkgs;
        [
          brightnessctl
          nautilus
          rpi-imager
        ]
      );
    };
}
