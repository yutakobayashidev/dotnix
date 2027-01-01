# The patched Nix, evaluated without the flake. The bootstrap runs on a 2 GB
# tmpfs, and going through the flake would fetch far more inputs than nixpkgs.
# It must stay the same derivation as the one in homeConfigurations.muse, which
# CI puts in the binary cache; flake-module.nix asserts that.
{
  system ? builtins.currentSystem,
}:
let
  lock = builtins.fromJSON (builtins.readFile ../../flake.lock);
  nixpkgs = builtins.fetchTree lock.nodes.${lock.nodes.root.inputs.nixpkgs}.locked;
in
(import nixpkgs {
  inherit system;
  config = { };
  overlays = [ ];
}).callPackage
  ./nix-xattr-retry/package.nix
  { }
