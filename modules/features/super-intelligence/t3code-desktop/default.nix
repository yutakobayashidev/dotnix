_:

{
  flake.modules.homeManager.t3code-desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.programs.t3code-desktop;

      # T3 Code has no settings toggle for telemetry. T3CODE_TELEMETRY_ENABLED
      # stops product analytics; T3CODE_OTEL_SDK_DISABLED stops OTLP traces.
      telemetryEnv = {
        T3CODE_TELEMETRY_ENABLED = "false";
        T3CODE_OTEL_SDK_DISABLED = "true";
      };

      # DO_NOT_TRACK also stops relay tracing, but other tools read it too, so
      # it is set only for the desktop app's process tree.
      appEnv = telemetryEnv // {
        DO_NOT_TRACK = "1";
      };

      package =
        if pkgs.stdenv.hostPlatform.isLinux then
          pkgs.symlinkJoin {
            inherit (pkgs.llm-agents.t3code-desktop) name meta;
            paths = [ pkgs.llm-agents.t3code-desktop ];
            nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
            postBuild = ''
              wrapProgram $out/bin/t3code-desktop ${
                lib.concatStringsSep " " (lib.mapAttrsToList (n: v: "--set ${n} ${v}") appEnv)
              }
            '';
          }
        else
          pkgs.llm-agents.t3code-desktop;
    in
    {
      options.my.programs.t3code-desktop.enable = lib.mkEnableOption "T3 Code Desktop";

      config = lib.mkIf cfg.enable {
        home.packages = [ package ];
        # The desktop app imports the login shell environment, and `t3` run
        # from a terminal reads it directly.
        home.sessionVariables = telemetryEnv;
      };
    };
}
