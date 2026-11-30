{
  config,
  lib,
  pkgs,
  ...
}:
let
  tailscale = lib.getExe config.services.tailscale.package;
  caddy = lib.getExe pkgs.caddy;
  sopsFile = ../../../secrets/beeper-mcp.yaml;
  port = "8443";
  socket = "/run/beeper-mcp/gateway.sock";
  caddyfile = pkgs.writeText "beeper-mcp.Caddyfile" ''
    {
      admin off
      persist_config off
      auto_https off
    }
    http:// {
      bind unix/${socket}
      @otherOrigin {
        header Origin *
        not header Origin https://um790-pro.tail29d068.ts.net:${port}
      }
      route {
        respond @otherOrigin 403
        handle /v0/mcp {
          rewrite * /v0/mcp
          reverse_proxy 127.0.0.1:23373 {
            header_up Host 127.0.0.1:23373
            header_up Authorization "Bearer {env.BEEPER_MCP_TOKEN}"
          }
        }
        respond 404
      }
    }
  '';
  start = pkgs.writeShellScript "beeper-mcp-proxy" ''
    token=$(<"$CREDENTIALS_DIRECTORY/beeper-token")
    if [[ ! "$token" =~ ^[A-Za-z0-9._~+/=-]+$ ]]; then
      echo 'Missing or invalid Beeper token' >&2
      exit 1
    fi
    export BEEPER_MCP_TOKEN="$token"
    exec ${caddy} run --config ${caddyfile} --adapter caddyfile
  '';
in
# Keep the listener off until the rotated credential is provisioned. Set the
# tailnet access policy for this dedicated port before adding the secret.
lib.mkIf (builtins.pathExists sopsFile) {
  sops.secrets.beeper-mcp-token = {
    inherit sopsFile;
    restartUnits = [ "beeper-mcp-gateway.service" ];
  };

  systemd.services.beeper-mcp-gateway = {
    description = "Beeper MCP bearer proxy";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = start;
      Environment = "XDG_DATA_HOME=/run/beeper-mcp";
      LoadCredential = "beeper-token:${config.sops.secrets.beeper-mcp-token.path}";
      DynamicUser = true;
      RuntimeDirectory = "beeper-mcp";
      RuntimeDirectoryMode = "0700";
      Restart = "on-failure";
      NoNewPrivileges = true;
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
      ];
      IPAddressDeny = "any";
      IPAddressAllow = "localhost";
    };
  };

  systemd.services.beeper-mcp-serve = {
    description = "Beeper MCP HTTPS endpoint on the tailnet";
    wantedBy = [ "multi-user.target" ];
    after = [
      "tailscaled.service"
      "beeper-mcp-gateway.service"
    ];
    requires = [
      "tailscaled.service"
      "beeper-mcp-gateway.service"
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${tailscale} serve --bg --yes --https=${port} unix:${socket}";
      ExecStop = "${tailscale} serve --https=${port} off";
    };
  };
}
