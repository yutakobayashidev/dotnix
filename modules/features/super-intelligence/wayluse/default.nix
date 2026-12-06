_:

{
  flake.modules.homeManager.wayluse =
    {
      config,
      lib,
      pkgs,
      inputs,
      ...
    }:
    let
      cfg = config.my.programs.wayluse;
      wayluseBin = lib.getExe pkgs.wayluse;

      # The signed release is versioned separately from the CLI. Its ID comes
      # from the CRX signing key; upstream's sample host manifest lists other IDs.
      extension = {
        id = "klncldamnbalkcjomiefjcmihoemkehi";
        version = "0.2.0";
        crxPath = pkgs.fetchurl {
          url = "https://github.com/nakasyou/wayluse/releases/download/extension%400.2.0/wayluse-extension-0.2.0.crx";
          hash = "sha256-8uyHidBULGju96BrF6XXJ80EpLRHVrzmZbQrTb8Cr2U=";
        };
      };

      # Native messaging manifests cannot pass arguments to the host executable.
      browserHost = pkgs.writeShellScript "wayluse-browser-host" ''
        exec ${wayluseBin} browser-host "$@"
      '';

      nativeMessagingHost =
        pkgs.writeTextDir "etc/chromium/native-messaging-hosts/com.wayluse.browser.json"
          (
            builtins.toJSON {
              name = "com.wayluse.browser";
              description = "wayluse browser bridge native messaging host";
              path = "${browserHost}";
              type = "stdio";
              allowed_origins = [ "chrome-extension://${extension.id}/" ];
            }
          );
    in
    {
      options.my.programs.wayluse.enable = lib.mkEnableOption "Wayluse";

      config = lib.mkIf cfg.enable {
        home.packages = [ pkgs.wayluse ];

        # Extend Chromium only when another module already enables it.
        programs.chromium = lib.mkIf config.programs.chromium.enable {
          extensions = [ extension ];
          nativeMessagingHosts = [ nativeMessagingHost ];
        };

        # Upstream recommends a per-user graphical-session unit instead of
        # `wayluse service install`, which writes mutable units with store paths.
        systemd.user.services.wayluse = {
          Unit = {
            Description = "Wayluse session daemon";
            After = [ "graphical-session-pre.target" ];
            PartOf = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${wayluseBin} daemon -q";
            Restart = "on-failure";
            RestartSec = "1s";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };

        programs.agent-skills = {
          sources.wayluse = {
            path = inputs.wayluse;
            subdir = "skills";
          };
          skills.explicit.wayluse = {
            from = "wayluse";
            path = "wayluse";
            # The skill mentions the npm package and `wayluse/sky` imports.
            rewriteCommands = false;
            transform =
              { original, ... }:
              builtins.replaceStrings
                [
                  "Start the daemon from a Wayland session where `WAYLAND_DISPLAY` points to the real compositor. Keep it running in a separate terminal.\n\n```sh\nwayluse daemon\n```"
                  "In another terminal, verify the daemon"
                ]
                [
                  "On this machine, Home Manager installs the CLI and runs the daemon as the `wayluse.service` systemd user unit. Do not start another `wayluse daemon`; check it with `systemctl --user status wayluse.service`."
                  "Verify the daemon"
                ]
                original;
          };
        };
      };
    };
}
