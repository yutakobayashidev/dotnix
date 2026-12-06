{ config, ... }:
let
  domain = "dav.home.yutakobayashi.com";
  port = 5232;
  dataDir = "/var/lib/radicale";
  # One repository per host and service, like home-assistant/backup.nix.
  repository = "s3:https://8b50ea3379fb9efb39ecef76cfcaa04a.r2.cloudflarestorage.com/restic-backup/${config.networking.hostName}/radicale";
in
{
  # CardDAV/CalDAV for contacts. DAVx⁵ on the phone syncs with it, and tansu
  # writes business cards into that address book (tansu ADR 0018). The name
  # resolves only inside the tailnet (coredns/README.md), so Radicale is not
  # reachable from the internet; it still requires a password per user.
  services = {
    radicale = {
      enable = true;
      settings = {
        server.hosts = [ "127.0.0.1:${toString port}" ];
        auth = {
          type = "htpasswd";
          htpasswd_filename = config.sops.secrets.radicale-htpasswd.path;
          htpasswd_encryption = "bcrypt";
        };
        # Plain .vcf/.ics files, so a restore is a file copy.
        storage.filesystem_folder = "${dataDir}/collections";
      };
      # Each user sees only their own collections.
      rights = {
        root = {
          user = ".+";
          collection = "";
          permissions = "R";
        };
        principal = {
          user = ".+";
          collection = "{user}";
          permissions = "RW";
        };
        collections = {
          user = ".+";
          collection = "{user}/[^/]+";
          permissions = "rw";
        };
      };
    };

    traefik.dynamicConfigOptions.http = {
      routers.radicale = {
        entryPoints = [
          "web"
          "websecure"
        ];
        rule = "Host(`${domain}`)";
        service = "radicale";
        tls.certResolver = "letsencrypt";
      };
      services.radicale.loadBalancer.servers = [ { url = "http://127.0.0.1:${toString port}"; } ];
    };

    # Off-site backup of the address books; contacts are not recoverable from
    # anywhere else once the phones sync a deletion.
    restic.backups.radicale = {
      inherit repository;
      passwordFile = config.sops.secrets.restic-password.path;
      environmentFile = config.sops.secrets.restic-r2-credentials.path;
      extraOptions = [ "s3.region=auto" ];
      initialize = true;
      paths = [ "${dataDir}/collections" ];
      timerConfig = {
        OnCalendar = "*-*-* 03:30:00";
        RandomizedDelaySec = "45m";
        Persistent = true;
      };
      pruneOpts = [
        "--keep-daily 14"
        "--keep-weekly 8"
        "--keep-monthly 12"
      ];
    };
  };

  sops.secrets = {
    radicale-htpasswd = {
      sopsFile = ../../../../secrets/radicale.yaml;
      owner = "radicale";
      restartUnits = [ "radicale.service" ];
    };
    restic-password.sopsFile = ../../../../secrets/restic-backup-B450M-Pro4.yaml;
  };
}
