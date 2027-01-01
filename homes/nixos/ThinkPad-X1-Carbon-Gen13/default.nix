{ inputs, username, ... }:

{
  imports = [ ../common.nix ];

  home-manager.users.${username} =
    { pkgs, ... }:
    let
      openNani = pkgs.writeShellScript "open-nani" ''
        set -euo pipefail
        ${pkgs.xdg-utils}/bin/xdg-open "$1"
        window_id="$(${pkgs.niri}/bin/niri msg --json windows | ${pkgs.jq}/bin/jq -r '[.[] | select(.app_id == "nani")] | first | .id // empty')"
        if [ -n "$window_id" ]; then
          ${pkgs.niri}/bin/niri msg action focus-window --id "$window_id"
        fi
      '';
    in
    {
      imports = [
        ../../desktop.nix
        ../desktop.nix
        # Temporarily disabled: the OpenBrief source is now private (rensheng).
        # inputs.openbrief.homeManagerModules.default
        inputs.onepassword-shell-plugins.hmModules.default
        inputs.temari.homeManagerModules.default
      ];
      my = {
        programs.course-cli.enable = true;
        programs.mcp.grafana.sopsFile = ../../../secrets/grafana-mcp.yaml;
        services = {
          activitywatch.enable = true;
          mpris-collector.enable = true;
        };
      };
      home.homeDirectory = "/home/${username}";
      home.packages = with pkgs; [
        alcom
        beatoraja
        blender
        moonlight-qt
        nordvpn.cli
        osu-lazer-bin
        tetrio-desktop
        unityhub
        vrc-get
        vrcx
      ];
      services = {
        # openbrief.enable = true; # Re-enable with the module import above.
        poweralertd.enable = true;
        # Workspaces and the Automatic Organization permission live in Temari's
        # own records, not here: grant it with `temari -w <dir> auto enable`.
        temari.enable = false;
        wallpaper.imagePath = "/home/${username}/wallpapers/lycoris-recoil-rain.jpg";
      };
      programs = {
        _1password-shell-plugins = {
          enable = true;
          plugins = with pkgs; [
            awscli2
            tea
          ];
        };
        firefox.profiles.nix.settings."security.enterprise_roots.enabled" = true;
      };
      programs.niri.settings.input.touchpad = {
        accel-speed = -0.2;
        natural-scroll = true;
      };
      programs.niri.settings.binds = {
        "Ctrl+J" = {
          repeat = false;
          action.spawn = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''
              selected_text="$(${pkgs.wl-clipboard}/bin/wl-paste --primary --no-newline)" || exit 0
              [ -n "$selected_text" ] || exit 0
              encoded_text="$(printf '%s' "$selected_text" | ${pkgs.jq}/bin/jq -sRr @uri)"
              exec ${openNani} "naniapp://translate?source=$encoded_text"
            ''
          ];
        };
        "Mod+Ctrl+J" = {
          repeat = false;
          action.spawn = [
            "${openNani}"
            "naniapp://translate"
          ];
        };
      };
      xdg.mimeApps.defaultApplications."x-scheme-handler/naniapp" = "nani.desktop";
    };
}
