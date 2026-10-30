{
  config,
  lib,
  username,
  ...
}:

{
  imports = [ ../common.nix ];

  home-manager.users.${username} = {
    imports = [
      ../../desktop.nix
      ../desktop.nix
      ./twitter-lite.nix
      ./beeper.nix
      ./beeper-agent-bridge.nix
      ./dsh.nix
      ./opencode.nix
      ./t3code.nix
      ./herdr-symphony
    ];
    # Use the same directory as Symphony's Claude worker. Recursive Home
    # Manager links coexist with its generated Claude plugin and local skills.
    programs.agent-skills.targets.claude = {
      dest = lib.mkForce "${config.home-manager.users.${username}.programs.claude-code.configDir}/skills";
      structure = lib.mkForce "link";
    };
    my.programs = {
      course-cli.enable = true;
      discrawl = {
        sopsFile = ../../../modules/features/productivity/discrawl/secrets.yaml;
        systemd.enable = true;
      };
      dsh.web = {
        enable = true;
        autoAuth = true;
        host = "100.91.91.87";
        publicUrl = "https://dsh.home.yutakobayashi.com/";
        trustedHosts = [ "dsh.home.yutakobayashi.com" ];
      };
    };
    services.codex-limit-auto-reset = {
      enable = true;
      # Keep expiry redemption, but leave low-quota decisions to advisory alerts.
      resetRemainingPercent = null;
      usagePollSeconds = 60;
      advisor.enable = true;
    };
    home.homeDirectory = "/home/${username}";
    services.wallpaper.imagePath = "/home/${username}/wallpapers/wp13990714.png";
  };
}
