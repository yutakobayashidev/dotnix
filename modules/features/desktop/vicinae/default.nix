{ inputs, ... }:

{
  flake.modules.homeManager.vicinae =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      system = pkgs.stdenv.hostPlatform.system;
      mkLinuxRayCastExtension =
        {
          name,
          rev,
          hash,
          apiVersion,
          cliHash,
        }:
        let
          raycastCli = pkgs.fetchurl {
            url = "https://cli.raycast.com/${apiVersion}/linux/ray";
            hash = cliHash;
            executable = true;
          };
        in
        inputs.vicinae-extensions.inputs.vicinae.lib.${system}.mkRayCastExtension {
          inherit name rev hash;
          buildPhase = "${raycastCli} build -e dist";
        };
      homeAssistant = inputs.vicinae-extensions.inputs.vicinae.lib.${system}.mkRayCastExtension {
        name = "homeassistant";
        rev = "0fdd29f13d354309e993894183977c4f4e5fa3e2";
        hash = "sha256-sB/B1AHd9CuKHV+Z0kvUANZxYGMaZARo932OWIaX++Y=";
      };
      searchMdn = mkLinuxRayCastExtension {
        name = "search-mdn";
        rev = "a03e4c58dd53593042397b412413afda7117790e";
        hash = "sha256-FNRbJuyBqM+k6SNkEzdMz9vfNsNgiq1kdKRlzPDSMsg=";
        apiVersion = "1.76.1";
        cliHash = "sha256-HQvbqCgGzBxuu+BcbhGHUGYi2e5CkhYhu2i86mZwysw=";
      };
      github = mkLinuxRayCastExtension {
        name = "github";
        rev = "00ddc630b0c8ba7e3136fff1ad5b200796a6ef65";
        hash = "sha256-j3Hsd+qgieVQicQlNau3zU16t0u/ALSZFWWCbKdeEdM=";
        apiVersion = "1.76.1";
        cliHash = "sha256-HQvbqCgGzBxuu+BcbhGHUGYi2e5CkhYhu2i86mZwysw=";
      };
    in
    {
      options.my.programs.vicinae.enable = lib.mkEnableOption "Vicinae application launcher";

      config = lib.mkIf config.my.programs.vicinae.enable {
        programs.vicinae = {
          enable = true;
          mutableSettings = true;
          systemd = {
            enable = true;
            autoStart = true;
          };

          settings = {
            launcher_window.layer_shell.enabled = true;
            font.size = 11;
            close_on_focus_loss = true;
            consider_preedit = true;
            pop_to_root_on_close = true;
            favicon_service = "twenty";
            search_files_in_root = true;
            window = {
              csd = true;
              opacity = 0.95;
              rounding = 10;
            };
          };

          extensions = with inputs.vicinae-extensions.packages.${system}; [
            nix
            niri
            zoxide-recent-directories
            ssh
            port-killer
            homeAssistant
            searchMdn
            github
            (inputs.vicinae-extensions.inputs.vicinae.lib.${system}.mkVicinaeExtension (finalAttrs: {
              pname = "ai-sessions";
              version = "0-unstable-2026-10-13";
              src = pkgs.fetchFromGitHub {
                owner = "yutakobayashidev";
                repo = "vicinae-extension-ai-session";
                rev = "eca5d64739cbedac1846f03d2ec78ef0c4620c0f";
                hash = "sha256-grRzsdjORAjdsAbiRflJNMz7mIN9Od4BxRi9eSvG3bI=";
              };
              npmDeps = pkgs.fetchNpmDeps {
                inherit (finalAttrs) src;
                hash = "sha256-3yNk6L+BZ2MPECW//rZ260mC2IOBZY59HSSWnWwGBwU=";
              };
              # esbuild needs its platform binary present during the offline npm rebuild.
              npmFlags = [ "--include=optional" ];
              npmConfigHook = pkgs.npmHooks.npmConfigHook;
            }))
            (inputs.vicinae-extensions.inputs.vicinae.lib.${system}.mkVicinaeExtension (finalAttrs: {
              pname = "ietf-rfc";
              version = "0-unstable-2026-08-01";
              src = pkgs.fetchFromGitea {
                domain = "git.yutakobayashi.com";
                owner = "yuta";
                repo = "vicinae-extension-ietf-rfc";
                rev = "f1183e1095dcfeb888a9c014489912545d70e50b";
                hash = "sha256-gqXGj+lGwr3HpzTe3/OaFI3yP0zttXC8tPrImgIXcqw=";
              };
              npmDeps = pkgs.fetchNpmDeps {
                inherit (finalAttrs) src;
                hash = "sha256-wquw08dKL/PsMcR460Ksf4sjl07jS4ZG/S3Bhe67FAs=";
              };
              npmConfigHook = pkgs.npmHooks.npmConfigHook;
            }))
          ];
        };

        systemd.user.services.vicinae.Service.Environment = [
          "_JAVA_AWT_WM_NONREPARENTING=1"
        ]
        ++ lib.mapAttrsToList (name: value: "${name}=${value}") (
          lib.filterAttrs (
            name: _:
            builtins.elem name [
              "CODEX_HOME"
              "CLAUDE_CONFIG_DIR"
            ]
          ) config.home.sessionVariables
        );
      };
    };
}
