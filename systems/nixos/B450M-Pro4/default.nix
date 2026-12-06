{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ../common.nix
    ../services/nextcloud
    ../services/navidrome
    ../services/immich
    ../services/moe
    ../services/kubo
    ../services/unifi
    ../services/gitea
    ../services/gitea-actions-runner
    ../services/home-assistant
    ../services/grafana
    ../services/rsshub
    ../services/pocket-id
    ../services/octo-sts
    ../services/noren
    ../services/simple-nostr-relay
    ../services/webhashtag-rust-server
    ../services/loki
    ../services/oura-metrics
    ../services/n8n
    ../services/niks3
    ../services/comin
    ../services/comin/monitoring.nix
    ../services/cloudflare-error-page
    ../services/traefik
    ../services/atuin
    ../services/coredns
    ../services/twitter-api-safe-relay
    ../services/rdt-gateway
    ../services/twitter-bookmark-snap
    ../services/twitter-lite
    ../services/dsh-web
    ../services/opencode-web
    ../services/t3code-web
    ../services/s3s
    ../services/aivisspeech
    ../services/voicevox
    ../services/starla
    ../services/uptime-kuma
    ../services/continuwuity
    ../services/omniroute
    ../services/birdclaw
    ../services/searxng
    ../services/linkding
    ../services/radicale
    inputs.openai-secure-tunnel-nix.nixosModules.tunnel-client
    inputs.disko.nixosModules.disko
    ./disko.nix
    ./livesync-backup-monitoring.nix
    inputs.nur-packages.nixosModules.px4_drv
  ];

  ext.security.secureboot.enable = true;
  my = {
    nix.remoteBuild.client.enable = true;
    system.impermanence.enable = true;
    profiles = {
      base.enable = true;
      development.enable = true;
      network.enable = true;
    };
    services.tailscale.initrd = {
      # Enable only after provisioning the auth key and validating Tailnet Lock.
      enable = false;
      kernelModules = [ "r8169" ];
      authorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIABdpbq18WuxHl3bigJsx7haTUvzufUa/9TKcuTBjn8g yuta-initrd-unlock"
      ];
    };
    services.livesync-backup = {
      enable = true;
      repository = "s3:https://8b50ea3379fb9efb39ecef76cfcaa04a.r2.cloudflarestorage.com/restic-backup/${config.networking.hostName}/livesync";
      settingsFile = config.sops.secrets.livesync-backup-settings.path;
      passwordFile = config.sops.secrets.livesync-backup-password.path;
      environmentFile = config.sops.secrets.restic-r2-credentials.path;
    };
    services.cloudflared-tunnel = {
      enable = true;
      id = "3e1ff621-e8bf-47d1-b095-4b5c15eec63c";
      credentialsFile = config.sops.secrets.cloudflared-tunnel.path;
    };
  };

  environment.persistence."/persist".directories = [ "/etc/ssh" ];

  boot = {
    loader.efi.canTouchEfiVariables = true;
    binfmt.emulatedSystems = [ "aarch64-linux" ];
    kernelPackages = pkgs.linuxPackages_latest;
    initrd = {
      luks.devices.cryptroot = {
        device = "/dev/disk/by-partlabel/cryptroot";
        bypassWorkqueues = true;
      };
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
        "usb_storage"
        "sd_mod"
        "ahci"
      ];
    };
    kernelModules = [
      "nvidia-uvm"
      "rtw88_8821au"
    ];
  };

  networking = {
    hostName = "B450M-Pro4";
    useDHCP = lib.mkDefault true;
    useNetworkd = true;
    nameservers = lib.mkForce [ "127.0.0.1" ];
    wireless = {
      enable = true;
      secretsFile = config.sops.secrets.wifi.path;
      networks."TP-Link_42B4_5G".pskRaw = "ext:home";
    };
  };

  # USB Wi-Fi may need several authentication attempts after a cold boot.
  systemd.network.wait-online.timeout = 300;

  # Loki throttles WAL writes when its filesystem exceeds 90% usage.
  services.loki.dataDir = "/srv/bulk/loki";

  fileSystems = {
    "/srv/bulk" = {
      device = "/dev/disk/by-label/bulk";
      fsType = "btrfs";
      options = [
        "subvol=@bulk"
        "compress=zstd:1"
        "noatime"
      ];
    };
    "/var/lib/gitea" = {
      device = "/dev/disk/by-label/bulk";
      fsType = "btrfs";
      options = [
        "subvol=@bulk/gitea"
        "compress=zstd:1"
        "noatime"
      ];
    };
    "/var/lib/immich" = {
      device = "/dev/disk/by-label/bulk";
      fsType = "btrfs";
      options = [
        "subvol=@bulk/immich"
        "compress=zstd:1"
        "noatime"
      ];
    };
    "/var/lib/immich-net-pics" = {
      device = "/dev/disk/by-label/bulk";
      fsType = "btrfs";
      options = [
        "subvol=@bulk/immich-net-pics"
        "compress=zstd:1"
        "noatime"
      ];
    };
    "/var/lib/nextcloud" = {
      device = "/dev/disk/by-label/bulk";
      fsType = "btrfs";
      options = [
        "subvol=@bulk/nextcloud"
        "compress=zstd:1"
        "noatime"
      ];
    };
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware = {
    enableRedistributableFirmware = true;
    cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    px4_drv.enable = true;
  };

  my.services.monitoring.enable = true;
  my.services.monitoring.scrapeHosts.UM790-Pro = "um790-pro.tail29d068.ts.net";
  my.services.agentTelemetry = {
    enable = true;
    mode = "server";
  };
  my.services.tibo-reset-monitor = {
    enable = true;
    webhookFile = config.sops.secrets.discord-infra-info.path;
  };
  my.services.alertmanager = {
    enable = true;
    notifications = {
      enable = true;
      sopsFile = ../../../secrets/alertmanager.yaml;
    };
  };
  my.services.roomAlerts = {
    enable = true;
    sensors = {
      "sensor.temperature_sensor_temperature" = {
        kind = "temperature";
        name = "Bedroom temperature";
      };
      "sensor.humidity_sensor_humidity" = {
        kind = "humidity";
        name = "Bedroom humidity";
      };
    };
  };
  my.services.tempo.enable = true;
  my.services.activitylog = {
    enable = true;
    authHash = "$2b$05$2rYnAMiVkGQSJlT3FZ7YIuj0a9nvYW8gXod8ebpYCYe8lILrgl0lu";
  };

  services = {
    # Remote builds and dependency tests can exceed Comin's 30-minute default.
    comin.buildTimeout = 2 * 60 * 60;
    prometheus.exporters.node = {
      enable = true;
      enabledCollectors = [ "systemd" ];
    };
    nginx.virtualHosts."localhost" = {
      listen = [
        {
          addr = "127.0.0.1";
          port = 8081;
        }
      ];
    };
    cloudflared.enable = true;
  };

  virtualisation.docker.enable = true;

  sops.secrets = {
    wifi = {
      owner = "wpa_supplicant";
      group = "wpa_supplicant";
    };
    restic-r2-credentials.sopsFile = ../../../secrets/restic-backup-B450M-Pro4.yaml;
    livesync-backup-settings.sopsFile = ../../../secrets/livesync-backup-B450M-Pro4.yaml;
    livesync-backup-password.sopsFile = ../../../secrets/livesync-backup-B450M-Pro4.yaml;
    cloudflared-tunnel.sopsFile = ./secrets.yaml;
  };

  my.devices.nvidia.enable = true;

  system.stateVersion = "25.11";
}
