{config, ...}: let
  domain = "attic.${config.domains.lab}";
  port = 8100;
  dbName = "atticd";
  dbUser = "atticd";
in {
  sops = {
    secrets."services/atticd/token" = {
      sopsFile = ../../../secrets/headless.yaml;
    };
    templates."atticd.env".content = ''
      ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64=${config.sops.placeholder."services/atticd/token"}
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

  services.caddy.virtualHosts.${domain}.extraConfig = ''
    reverse_proxy localhost:${toString port}
  '';

  services.atticd = {
    enable = true;
    environmentFile = config.sops.templates."atticd.env".path;
    mode = "monolithic";

    # https://github.com/zhaofengli/attic/blob/7a19204df10d606c5070e6bb72615c3461900c05/server/src/config-template.toml
    settings = {
      listen = "127.0.0.1:${toString port}";
      allowed-hosts = [domain];
      api-endpoint = "https://${domain}/";
      jwt = {}; # Leave absent (falls back to env var)
      database.url = "postgresql:///${dbName}?host=/run/postgresql&user=${dbUser}";
      storage = {
        type = "local";
        path = "/var/lib/atticd/storage";
      };

      garbage-collection = {
        # Interval to run GC at
        #
        # If zero, scheduled GC is disabled, but can be ran manually
        # with `atticd --mode garbage-collector-once`.
        interval = "12 hours";

        # Default retention period
        #
        # Zero (default) means time-based garbage-collection is
        # disabled by default.
        default-retention-period = "6 months";
      };

      # Data chunking
      #
      # Warning: If you change any of the values here, it will be
      # difficult to reuse existing chunks for newly-uploaded NARs
      # since the cutpoints will be different. As a result, the
      # deduplication ratio will suffer for a while after the change.
      chunking = {
        # The minimum NAR size to trigger chunking
        #
        # If 0, chunking is disabled entirely for newly-uploaded NARs.
        # If 1, all NARs are chunked.
        nar-size-threshold = 64 * 1024; # 64 KiB

        # The preferred minimum size of a chunk, in bytes
        min-size = 16 * 1024; # 16 KiB

        # The preferred average size of a chunk, in bytes
        avg-size = 64 * 1024; # 64 KiB

        # The preferred maximum size of a chunk, in bytes
        max-size = 256 * 1024; # 256 KiB
      };
    };
  };
}
