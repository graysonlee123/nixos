{
  config,
  lib,
  ...
}: {
  sops.secrets."services/cloudflared/certificate".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/AccountTag".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/TunnelSecret".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/TunnelID".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/Endpoint".sopsFile = ../../../secrets/headless.yaml;

  sops.templates."cloudflared/credentials".content = builtins.toJSON {
    AccountTag = config.sops.placeholder."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/AccountTag";
    TunnelSecret = config.sops.placeholder."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/TunnelSecret";
    TunnelID = config.sops.placeholder."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/TunnelID";
    Endpoint = config.sops.placeholder."services/cloudflared/tunnels/graysn.com-sulaco/credentialsFile/Endpoint";
  };

  services.cloudflared.enable = true;
  services.cloudflared = {
    # Generate authentication token (on Sulaco):
    #
    # sudo , cloudflared login
    # sops set secrets/headless.yaml '["services"]["cloudflared"]["certificate"]' "\"<token>\""
    certificateFile = config.sops.secrets."services/cloudflared/certificate".path;

    # Create tunnels (on Sulaco):
    #
    # sudo , cloudflared tunnel list
    # sudo , cloudflared tunnel create <domain>-<host>
    # sudo cat /root/.cloudflared/<id>.json
    #
    # sops set secrets/headless.yaml '["services"]["cloudflared"]["tunnels"]["graysn.com-sulaco"]["credentialsFile"]["AccountTag"]' "\"<value>\""
    # sops set secrets/headless.yaml '["services"]["cloudflared"]["tunnels"]["graysn.com-sulaco"]["credentialsFile"]["TunnelSecret"]' "\"<...>\""
    # sops set secrets/headless.yaml '["services"]["cloudflared"]["tunnels"]["graysn.com-sulaco"]["credentialsFile"]["TunnelID"]' "\"<...>\""
    # sops set secrets/headless.yaml '["services"]["cloudflared"]["tunnels"]["graysn.com-sulaco"]["credentialsFile"]["Endpoint"]' "\"<...>\""
    #
    # Set DNS records:
    # CNAME <subdomain>.graysn.com <tunnel-id>.cfargotunnel.com
    tunnels."${config.domains.personal}-sulaco" = let
      matches = lib.filter (m: m != null) (map (builtins.match "(.*:)?([0-9]{2,5}):[0-9]{2,5}") config.virtualisation.oci-containers.containers.mediacms-web.ports);
      port =
        if matches == []
        then throw "No matches for CloudFlare Tunnel."
        else builtins.elemAt (builtins.head matches) 1;
    in {
      certificateFile = config.sops.secrets."services/cloudflared/certificate".path;
      credentialsFile = config.sops.templates."cloudflared/credentials".path;
      default = "http_status:404";
      ingress."clips.${config.domains.personal}" = "http://localhost:${port}";
      originRequest.connectTimeout = "60s";
    };
  };
}
