{ inputs, ... }:

{
  flake.modules.nixos.skydive-niri =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.my.programs.skydive-niri.enable =
        lib.mkEnableOption "skydive-niri, a Linux client for OpenAI Skydive";

      config = lib.mkIf config.my.programs.skydive-niri.enable {
        environment.systemPackages = [
          inputs.skydive-niri.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };
    };
}
