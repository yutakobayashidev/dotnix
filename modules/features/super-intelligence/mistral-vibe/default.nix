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
              (s: s // lib.optionalAttrs (s.headers or { } != { }) {
                auth = {
                  type = "static";
                  inherit (s) headers;
                };
              })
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
    in
    {
      options.my.programs.mistral-vibe = {
        enable = lib.mkEnableOption "Mistral Vibe CLI";

        settings = lib.mkOption {
          type = lib.types.attrsOf lib.types.anything;
          default = { };
          description = ''
            Extra ~/.vibe/config.toml settings. `mcp_servers` declared here are
            appended after the servers merged from `programs.mcp.servers`.
          '';
          example = lib.literalExpression ''
            {
              theme = "tokyo-night";
              tools.connector_web_search_open_url.permission = "always";
            }
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        home.packages = [ pkgs.llm-agents.mistral-vibe ];

        programs.mistral-vibe = {
          enable = true;
          package = pkgs.llm-agents.mistral-vibe;
          settings =
            cfg.settings
            // lib.optionalAttrs (config.programs.mcp.enable && sharedMcpServers != [ ]) {
              mcp_servers = sharedMcpServers ++ (cfg.settings.mcp_servers or [ ]);
            };
        };
      };
    };
}
