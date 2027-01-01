# Standalone Home Manager output for the Muse VM, which has no system
# configuration and so does not fit the `hosts` table.
{
  config,
  inputs,
  lib,
  self,
  withSystem,
  ...
}:

let
  system = "x86_64-linux";

  muse = withSystem system (
    { pkgs, ... }:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = pkgs.extend (
        _final: _prev: {
          ax = inputs.ax.packages.${system}.default;
          gh-graph = inputs.gh-graph.packages.${system}.default;
          gh-nippou = inputs.gh-nippou.packages.${system}.default;
          repiq = inputs.repiq.packages.${system}.default;
        }
      );
      extraSpecialArgs = {
        inherit inputs;
        helpers = import ../../lib/helpers { inherit lib; };
        dotfilesDir = self.outPath;
      };
      modules = [
        inputs.agent-skills.homeManagerModules.default
        inputs.nix-index-database.homeModules.nix-index
        inputs.sops-nix.homeManagerModules.sops
        ./.
      ]
      # A 600 MB wallet CLI that other hosts install unconditionally.
      ++ lib.attrValues (removeAttrs config.flake.modules.homeManager [ "kohaku-cli" ]);
    }
  );
in
{
  flake.homeConfigurations.muse = muse;

  # Building this in CI also fills the binary cache. The VM depends on that: it
  # has no Nix sandbox, and the bootstrap has no room to compile Nix.
  perSystem =
    args:
    lib.optionalAttrs (args.system == system) {
      checks.home-muse =
        assert lib.assertMsg (
          (import ./bootstrap.nix { inherit system; }).drvPath == muse.config.nix.package.drvPath
        ) "homes/muse/bootstrap.nix and homeConfigurations.muse build different Nix derivations";
        muse.activationPackage;
    };
}
