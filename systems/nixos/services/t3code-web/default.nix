_:

{
  # T3 Code runs as the personal user on UM790-Pro; TLS terminates here on B450M-Pro4.
  services.traefik.dynamicConfigOptions.http = {
    routers.t3code-web = {
      entryPoints = [ "websecure" ];
      rule = "Host(`t3.home.yutakobayashi.com`)";
      service = "t3code-web";
      middlewares = [ "t3code-web-tailnet" ];
      tls.certResolver = "letsencrypt";
    };
    services.t3code-web.loadBalancer.servers = [
      { url = "http://um790-pro.tail29d068.ts.net:3773"; }
    ];
    middlewares.t3code-web-tailnet.ipAllowList.sourceRange = [
      "100.64.0.0/10"
      "fd7a:115c:a1e0::/48"
    ];
  };
}
