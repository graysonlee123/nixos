{
  lib,
  config,
  ...
}: let
  user =
    (lib.findSingle (x: x.name == "linkding") null null config.services.postgresql.ensureUsers).name;
in {
  sops.secrets = {
    "services/postgres/linkding/superuser_username" = {};
    "services/postgres/linkding/superuser_password" = {};
  };

  sops.templates."postgres/linkding.env" = {
    owner = config.services.linkding.user;
    content = ''
      LD_SUPERUSER_NAME=${config.sops.placeholder."services/postgres/linkding/superuser_username"}
      LD_SUPERUSER_PASSWORD=${config.sops.placeholder."services/postgres/linkding/superuser_password"}
    '';
  };

  services.linkding = {
    enable = true;
    address = "127.0.0.1";
    dataDir = "/var/lib/linkding";
    database.host = "/run/postgresql";
    database.type = "postgres";
    database.user = user;
    environmentFile = config.sops.templates."postgres/linkding.env".path;
    port = 9090;
  };
}
