{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.t3code;
  # Outside T3's own service launcher, `t3 serve` prints a one-time
  # administrative pairing token, URL and QR code on stdout. Keep them out of
  # the journal; pair with `t3 pair` instead. `exec` keeps t3 as MainPID.
  serve = pkgs.writeShellScript "t3code-serve" ''
    exec ${lib.getExe' cfg.package "t3"} serve ${lib.escapeShellArgs cfg.server.extraArgs} \
      > >(${lib.getExe pkgs.gnugrep} --line-buffered -a -v -E \
        '^(Token|Pairing URL|App link):|#token=|▀|▄|█')
  '';
in
{
  # Headless T3 Code server; B450M-Pro4 terminates TLS for the tailnet.
  programs.t3code = {
    enable = true;
    package = pkgs.llm-agents.t3code;
    server = {
      enable = true;
      extraArgs = [
        "--host"
        "100.91.91.87"
        "--port"
        "3773"
      ];
    };
  };

  systemd.user.services.t3code.Service = {
    ExecStart = lib.mkForce "${serve}";
    WorkingDirectory = config.home.homeDirectory;
    UnsetEnvironment = [
      "DISPLAY"
      "WAYLAND_DISPLAY"
      "XDG_CURRENT_DESKTOP"
    ];
    # The package only prefixes agent CLIs; git, gh and user tools come from here.
    Environment = [
      "HOME=${config.home.homeDirectory}"
      "CLAUDE_CONFIG_DIR=${config.home.sessionVariables.CLAUDE_CONFIG_DIR}"
      "CODEX_HOME=${config.home.sessionVariables.CODEX_HOME}"
      "CODEX_MCP_NODE_PATH=${config.home.sessionVariables.CODEX_MCP_NODE_PATH}"
      "SESSION_TTS_DISABLED=1"
      "PATH=${
        lib.concatStringsSep ":" (
          config.home.sessionPath
          ++ [
            "${config.home.profileDirectory}/bin"
            "/run/wrappers/bin"
            "/run/current-system/sw/bin"
          ]
        )
      }"
      "SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt"
      "BROWSER=${pkgs.coreutils}/bin/true"
      # Opt out of product analytics (ingest.t3.codes) and relay tracing.
      # T3 Code has no settings toggle; agents it spawns inherit these too.
      "T3CODE_TELEMETRY_ENABLED=false"
      "DO_NOT_TRACK=1"
      "T3CODE_OTEL_SDK_DISABLED=true"
    ];
    UMask = "0077";
  };
}
