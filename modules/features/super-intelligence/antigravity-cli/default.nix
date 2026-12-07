_:

{
  flake.modules.homeManager."antigravity-cli" =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.programs.antigravity-cli;
    in
    {
      options.my.programs.antigravity-cli.enable = lib.mkEnableOption "Antigravity CLI";

      config = lib.mkIf cfg.enable {
        home.packages = [ pkgs.llm-agents.antigravity-cli ];
      };
    };
}
