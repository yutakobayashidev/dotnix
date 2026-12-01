# Publish the beeper-agent-bridge MCP endpoint (a user service on 127.0.0.1:8787) to the tailnet.
# Serve's HTTPS ports are 443, 8443, and 10000; the first two are taken on this host.
{ config, lib, ... }:

let
  tailscale = lib.getExe config.services.tailscale.package;
  port = "10000";
in
{
  systemd.services.beeper-agent-bridge-serve = {
    description = "beeper-agent-bridge MCP endpoint on the tailnet";
    wantedBy = [ "multi-user.target" ];
    after = [ "tailscaled.service" ];
    requires = [ "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${tailscale} serve --bg --yes --https=${port} http://127.0.0.1:8787";
      ExecStop = "${tailscale} serve --https=${port} off";
    };
  };
}
