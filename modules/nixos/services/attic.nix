{
  config,
  pkgs,
  ...
}: let
  dbName = "atticd";
  dbUser = "atticd";
  port = 3982;
  secretFile = "atticd.env";
  secret = "services/atticd/secret";
in {
  environment.systemPackages = [pkgs.attic-client];

  sops = {
    secrets.${secret} = {
      owner = config.services.atticd.user;
      group = config.services.atticd.group;
      sopsFile = ../../../secrets/headless.yaml;
    };
    templates.${secretFile}.content = ''
      ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64=${config.sops.placeholder.${secret}}
    '';
  };

  services.postgresql = {
    ensureDatabases = [dbName];
    ensureUsers = [
      {
        name = dbUser;
        ensureDBOwnership = true;
      }
    ];
  };

  services.atticd = {
    enable = true;
    environmentFile = config.sops.templates.${secretFile}.path;
    mode = "monolithic";
    settings = {
      listen = "[::]:${toString port}";
      database.url = "postgresql:///${dbName}?host=/run/postgresql&user=${dbUser}";
      storage = {
        type = "local";
        path = "/var/lib/atticd";
      };
      garbage-collection = {
        interval = "12 hours";
        default-retention-period = "60 days";
      };
    };
  };
}
