{ pkgs, username, ... }:

{
  imports = [ ../common.nix ];

  home-manager.users.${username} = {
    imports = [
      ../../desktop.nix
      ../desktop.nix
    ];
    my.programs.mcp.enable = true;
    home.packages = with pkgs; [
      alcom
      beatoraja
      blender
      bs-manager
      davinci-resolve
      dmmgameplayerfastlauncher
      lmstudio
      lutris
      modrinth-app
      osu-lazer-bin
      (prismlauncher.override {
        jdks = [
          jdk25
          jdk21
          jdk17
          jdk8
        ];
      })
      protonup-qt
      # Stable still ships the same 0.10.42 binary with EOL Electron 29.
      stable.sidequest
      tetrio-desktop
      unityhub
      vrc-get
      vrcx
      wayvr
      winetricks
    ];
    home.homeDirectory = "/home/${username}";
  };
}
