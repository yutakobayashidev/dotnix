_:

{
  flake.modules.nixos.omniroute =
    { pkgs, ... }:
    {
      services.omniroute.package = pkgs.omniroute.overrideAttrs (old: {
        # Next.js otherwise starts 15 page-data workers on UM790, ignoring
        # the Nix builder's four-core allocation.
        postPatch = (old.postPatch or "") + ''
          substituteInPlace next.config.mjs \
            --replace-fail 'experimental: {' 'experimental: { cpus: 2,'
        '';
      });
    };
}
