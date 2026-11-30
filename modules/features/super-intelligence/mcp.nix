_:

{
  flake.modules.homeManager."mcp" =
    {
      inputs,
      lib,
      config,
      pkgs,
      ...
    }:
    let
      cfg = config.my.programs.mcp;
      beeperUrl = "https://um790-pro.tail29d068.ts.net/v0/mcp";
      unpaywallEnv.UNPAYWALL_EMAIL = "hi@yutakobayashi.com";
      stdioEnv = {
        MCP_LOG_LEVEL = "info";
        MCP_TRANSPORT_TYPE = "stdio";
      };
    in
    {
      imports = [ inputs.mcp-servers-nix.homeManagerModules.default ];

      options.my.programs.mcp = {
        enable = lib.mkEnableOption "Model Context Protocol Servers";

        beeper.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Register the shared Beeper MCP endpoint on the tailnet.";
        };

        grafana.sopsFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Sops file containing grafana-mcp-token; setting it enables Grafana MCP.";
        };

      };

      config = lib.mkIf cfg.enable {
        sops.secrets = lib.optionalAttrs (cfg.grafana.sopsFile != null) {
          grafana-mcp-token.sopsFile = cfg.grafana.sopsFile;
        };

        programs = {
          mcp = {
            enable = true;

            servers =
              lib.optionalAttrs cfg.beeper.enable {
                beeper.url = beeperUrl;
              }
              // {
                deepwiki = {
                  url = "https://mcp.deepwiki.com/mcp";
                };

                # Obsidian vault "garden" served by yutakobayashidev/livesync-workers; clients sign in with OAuth.
                garden = {
                  url = "https://livesync-workers.yutakobayashi.workers.dev/mcp";
                };

                atuin = {
                  command = lib.getExe pkgs.atuin;
                  args = [ "mcp" ];
                };

                clinicaltrials = {
                  command = lib.getExe pkgs.clinicaltrialsgov-mcp-server;
                  env = stdioEnv;
                };
                crossref = {
                  command = lib.getExe pkgs.crossref-mcp-server;
                  env = stdioEnv;
                };
                openalex = {
                  command = lib.getExe pkgs.openalex-mcp-server;
                  env = stdioEnv;
                };
                pubmed = {
                  command = lib.getExe pkgs.pubmed-mcp-server;
                  env = stdioEnv // unpaywallEnv;
                };
                semantic-scholar.command = lib.getExe pkgs.semanticscholar-mcp;
                unpaywall = {
                  command = lib.getExe pkgs.unpaywall-mcp;
                  env = unpaywallEnv;
                };
              };
          };

          codex.settings.mcp_servers.beeper =
            lib.mkIf (cfg.beeper.enable && config.programs.codex.enableMcpIntegration)
              {
                url = beeperUrl;
                bearer_token_env_var = "BEEPER_ACCESS_TOKEN";
              };

          claude-code.mcpServers.beeper =
            lib.mkIf (cfg.beeper.enable && config.programs.claude-code.enableMcpIntegration)
              {
                url = beeperUrl;
                headers.Authorization = "Bearer \${BEEPER_ACCESS_TOKEN}";
              };
        };

        mcp-servers = {
          programs = {
            grafana = lib.mkIf (cfg.grafana.sopsFile != null) {
              enable = true;
              env.GRAFANA_URL = "https://grafana.home.yutakobayashi.com";
              passwordCommand.GRAFANA_SERVICE_ACCOUNT_TOKEN = [
                "${pkgs.coreutils}/bin/cat"
                config.sops.secrets.grafana-mcp-token.path
              ];
            };
            context7.enable = true;
            playwright.enable = true;
            time = {
              enable = true;
              args = [ "--local-timezone=Asia/Tokyo" ];
            };
          };

          settings.servers = {
            searxng = {
              command = lib.getExe pkgs.mcp-searxng;
              env.SEARXNG_URL = "https://search.home.yutakobayashi.com";
            };
          };
        };
      };
    };
}
