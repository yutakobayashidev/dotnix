{ lib, ... }:

import ../../lib/mkProfile.nix { inherit lib; } {
  name = "development";

  home =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    {
      my.programs = {
        amp.enable = lib.mkDefault true;
        agent-browser.enable = lib.mkDefault true;
        agent-skills.enable = lib.mkDefault true;
        ast-grep.enable = lib.mkDefault true;
        before-and-after.enable = lib.mkDefault true;
        repiq.enable = lib.mkDefault true;
        ax.enable = lib.mkDefault true;
        babashka.enable = lib.mkDefault true;
        claude-code.enable = lib.mkDefault true;
        codex.enable = lib.mkDefault true;
        mcp.enable = lib.mkDefault true;
        copilot-cli.enable = lib.mkDefault true;
        cursor-agent.enable = lib.mkDefault true;
        dsh.enable = lib.mkDefault true;
        fast-resume.enable = lib.mkDefault true;
        grok.enable = lib.mkDefault true;
        herdr.enable = lib.mkDefault true;
        hunk.enable = lib.mkDefault true;
        gh.enable = lib.mkDefault true;
        lazydsh.enable = lib.mkDefault true;
        markitdown.enable = lib.mkDefault true;
        mistral-vibe = {
          enable = lib.mkDefault true;
          # ~/.vibe/config.toml is managed via programs.mistral-vibe.settings,
          # so runtime preferences live here.
          settings = lib.mkDefault {
            theme = "tokyo-night";
            tools.connector_web_search_open_url.permission = "always";
          };
        };
        omp.enable = lib.mkDefault true;
        opencode.enable = lib.mkDefault true;
        oracle.enable = lib.mkDefault true;
        pi.enable = lib.mkDefault true;
        similarity-ts.enable = lib.mkDefault true;
      };

      home.packages =
        with pkgs;
        [
          bumblebee
          cloc
          ni
          nil
          nix-init
          rinkaku
          taplo
          vhs
          whichllm
        ]
        ++ lib.optionals (config.my.profiles.desktop.enable && pkgs.stdenv.hostPlatform.isLinux) [
          # android-studio
          tableplus
        ];
    };
}
