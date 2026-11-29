{
  config,
  lib,
  pkgs,
  ...
}:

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
    WorkingDirectory = config.home.homeDirectory;
    UnsetEnvironment = [
      "DISPLAY"
      "WAYLAND_DISPLAY"
      "XDG_CURRENT_DESKTOP"
    ];
    # The package only prefixes agent CLIs; git, gh and user tools come from here.
    Environment = [
      "HOME=${config.home.homeDirectory}"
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
    ];
    UMask = "0077";
  };
}
