{
  config,
  pkgs,
  lib,
  ...
}: {
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_17;
    settings = {
      listen_addresses = lib.mkForce "localhost,${config.lan.dockerBridge},${config.lan.dockerMediaCMSBridge}";
    };
    authentication = lib.mkAfter ''
      host kaneo    kaneo    ${config.lan.dockerSubnet}         scram-sha-256
      host mediacms mediacms ${config.lan.dockerMediaCMSSubnet} scram-sha-256
    '';
    # TODO: Move into corresponding modules
    ensureDatabases = [
      "vikunja"
      "linkding"
      "kaneo"
    ];
    # TODO: Move into corresponding modules
    ensureUsers = [
      {
        name = "vikunja";
        ensureDBOwnership = true;
      }
      {
        name = "linkding";
        ensureDBOwnership = true;
      }
      {
        name = "kaneo";
        ensureDBOwnership = true;
      }
      {
        name = "gray";
        ensureClauses.superuser = true;
      }
    ];
  };

  systemd.services.postgresql = {
    after = [
      "docker.service"
      "network-online.target"
    ];
    wants = [
      "docker.service"
      "network-online.target"
    ];
  };
}
