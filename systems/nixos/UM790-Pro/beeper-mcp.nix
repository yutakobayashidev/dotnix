{
  config,
  lib,
  ...
}:
let
  tailscale = lib.getExe config.services.tailscale.package;
  path = "/v0/mcp";
in
{
  systemd.services.beeper-mcp-serve = {
    description = "Beeper MCP HTTPS endpoint on the tailnet";
    wantedBy = [ "multi-user.target" ];
    after = [ "tailscaled.service" ];
    requires = [ "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${tailscale} serve --bg --https=443 --set-path=${path} http://127.0.0.1:23373${path}";
      ExecStop = "${tailscale} serve --https=443 --set-path=${path} off";
    };
  };
}
