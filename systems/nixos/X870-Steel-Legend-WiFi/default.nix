{
  config,
  inputs,
  lib,
  modulesPath,
  pkgs,
  ...
}:

{
  imports = [
    ../common.nix
    ../services/comin
    ../services/comfyui
    ../services/llm
    ../services/wivrn
    (modulesPath + "/installer/scan/not-detected.nix")
    ../desktop.nix
    inputs.disko.nixosModules.disko
    ./disko.nix
  ];

  dualboot.enable = true;
  my = {
    programs.streamcontroller.enable = true;
    services.sunshine.enable = true;
    devices.nvidia.enable = true;
    system.impermanence.enable = true;
    profiles = {
      base.enable = true;
      communication.enable = true;
      desktop.enable = true;
      media.enable = true;
      network.enable = true;
      productivity.enable = true;
      security.enable = true;
    };
  };

  # Keep Lanzaboote off until NixOS and Windows both boot and the sbctl keys exist.
  # See docs/systems/X870-Steel-Legend-WiFi.md.
  ext.security.secureboot.enable = false;

  boot = {
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot.enable = !config.ext.security.secureboot.enable;
    };
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
        "usb_storage"
        "sd_mod"
        "ahci"
      ];
      kernelModules = [ ];
    };
    kernelModules = [
      "kvm-amd"
      "nvidia-uvm"
      # Onboard MediaTek RZ717 (MT7925); firmware is enabled below.
      "mt7925e"
    ];
    extraModulePackages = [ ];
  };

  networking = {
    hostName = "X870-Steel-Legend-WiFi";
    useDHCP = lib.mkDefault true;
    networkmanager.enable = true;
  };

  services = {
    # Remote OpenCode clients connect through the trusted tailscale0 interface.
    # Keep openFirewall disabled so port 11434 is not exposed on other interfaces.
    ollama.host = "0.0.0.0";

    openssh.hostKeys = [
      {
        path = "/persist/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];

    prometheus.exporters.node = {
      enable = true;
      enabledCollectors = [ "systemd" ];
    };

    logind.settings.Login = {
      HandlePowerKey = "ignore";
      HandlePowerKeyLongPress = "poweroff";
    };
  };

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  programs.alvr.enable = true;

  sops.age = {
    keyFile = lib.mkForce "/persist/var/lib/sops-nix/key.txt";
    sshKeyPaths = lib.mkForce (map (key: key.path) config.services.openssh.hostKeys);
    generateKey = true;
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware = {
    enableRedistributableFirmware = true;
    cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  };

  system.stateVersion = "27.05";
}
