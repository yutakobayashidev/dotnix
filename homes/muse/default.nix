# Home Manager configuration for the VM of Muse, Meta's personal agent.
# See docs/systems/Muse.md.
{ lib, pkgs, ... }:

let
  nix = pkgs.callPackage ./nix-xattr-retry/package.nix { };
in
{
  imports = [ ../common.nix ];

  # The agent is root in a user namespace; /home/hatch has no matching user.
  home = {
    username = "root";
    homeDirectory = "/home/hatch";
    packages = [
      nix
      pkgs.nil
      pkgs.nixfmt
    ];
  };

  nix = {
    package = nix;
    extraOptions = builtins.readFile ./nix.conf;
  };

  my = {
    profiles.base.enable = true;
    programs = {
      ast-grep.enable = true;
      ax.enable = true;
      gh.enable = true;
      repiq.enable = true;
      # The editor and its language servers are several GiB, and large writes are
      # what the VM fails on.
      neovim.enable = lib.mkForce false;
    };
  };

  # systemd is PID 1, but there is no user manager to talk to.
  systemd.user.enable = false;

  # The sync server is only reachable over Tailscale.
  programs.atuin.settings.auto_sync = lib.mkForce false;
}
