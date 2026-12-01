# beeper-agent-bridge and muse-link next to the Beeper Server on this host.
# https://github.com/yutakobayashidev/beeper-agent-bridge
{
  config,
  inputs,
  pkgs,
  ...
}:

let
  stateHome = config.xdg.stateHome;
  museLinkToken = "${stateHome}/muse-link/bearer-token";
  # Only digests and paths: the operator configuration holds no secret values.
  bridgeConfig = pkgs.writeText "beeper-agent-bridge.json" (
    builtins.toJSON {
      connections = [
        {
          # Muse connects through its Tailscale integration and a custom connector, with the
          # token in secrets/beeper-agent-bridge.yaml (muse-connection-token).
          id = "muse";
          tokenSha256 = "245342606adbbd8d470b8e69b5e04c005f5088ed99c0281e01a65ece2747b26e";
          receiver = {
            type = "webhook";
            url = "http://127.0.0.1:8788/v1/messages";
            tokenFile = museLinkToken;
            idempotent = true;
          };
        }
      ];
      callbackDestinations = { };
    }
  );
in
{
  imports = [ inputs.beeper-agent-bridge.homeManagerModules.default ];

  sops.secrets = {
    beeper-agent-bridge-beeper-token = {
      sopsFile = ../../../secrets/beeper-mcp.yaml;
      key = "beeper-mcp-token";
    };
    muse-link-sdk-token = {
      sopsFile = ../../../secrets/beeper-agent-bridge.yaml;
      key = "muse-sdk-token";
    };
  };

  services.beeper-agent-bridge = {
    enable = true;
    beeperTokenFile = config.sops.secrets.beeper-agent-bridge-beeper-token.path;
    configFile = "${bridgeConfig}";
    after = [
      "beeper-server.service"
      "sops-nix.service"
    ];
  };

  services.muse-link = {
    enable = true;
    tokenFile = museLinkToken;
    sdkTokenFile = config.sops.secrets.muse-link-sdk-token.path;
  };

  systemd.user.services.muse-link.Unit = {
    Requires = [ "sops-nix.service" ];
    After = [ "sops-nix.service" ];
  };
}
