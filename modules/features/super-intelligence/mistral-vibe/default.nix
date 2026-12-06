_:

{
  flake.modules.homeManager."mistral-vibe" =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.programs.mistral-vibe;

      # Vibe-owned ~/.vibe/config.toml defaults, kept module-internal like the
      # other agent modules. Home Manager owns the file, so preferences that
      # used to be set at runtime live here.
      vibeSettings = {
        theme = "tokyo-night";
        default_approval_policy = "smart-approve";
        tools.connector_web_search_open_url.permission = "always";
      };

      # Convert a programs.mcp.servers entry into Vibe's [[mcp_servers]] shape:
      # an array element tagged with `transport` and `name`.
      toVibeServer =
        name: server:
        let
          enabled = lib.hm.mcp.resolveEnabled server;
          transformed = lib.hm.mcp.transformMcpServer {
            inherit server;
            exclude = [
              "enabled"
              "headers"
              "type"
            ];
            extraTransforms = [
              (
                s:
                s
                // lib.optionalAttrs (s.headers or { } != { }) {
                  auth = {
                    type = "static";
                    inherit (s) headers;
                  };
                }
              )
              (lib.hm.mcp.wrapEnvFilesCommand { inherit pkgs name; })
            ];
          };
        in
        transformed
        // {
          inherit name;
          transport = if transformed ? command then "stdio" else "streamable-http";
        }
        // lib.optionalAttrs (enabled != null) {
          disabled = !enabled;
        };

      sharedMcpServers = lib.mapAttrsToList toVibeServer config.programs.mcp.servers;

      settingsFile = (pkgs.formats.toml { }).generate "config.toml" (
        vibeSettings
        // lib.optionalAttrs (config.programs.mcp.enable && sharedMcpServers != [ ]) {
          mcp_servers = sharedMcpServers;
        }
      );
    in
    {
      options.my.programs.mistral-vibe.enable = lib.mkEnableOption "Mistral Vibe CLI";

      config = lib.mkIf cfg.enable {
        home.packages = [ pkgs.llm-agents.mistral-vibe ];

        # Vibe CLI owns ~/.vibe/config.toml at runtime, so activation merges the
        # declared settings into the existing file instead of linking to the
        # Nix store. Runtime changes (e.g., default_approval_policy via /config)
        # persist between activations; declared keys are re-applied on switch.
        home.activation.mistralVibeMutableSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
          lib.hm.generators.mkImpureConfigMerger {
            inherit pkgs;
            format = "toml";
            empty = "{}";
            jqOperation = "$dynamic * $static";
            path = "${config.home.homeDirectory}/.vibe/config.toml";
            staticSettings = settingsFile;
          }
        );
      };
    };
}
