{
  config,
  lib,
  ...
}: let
  port = 5173;
  postgres = {
    database =
      lib.findFirst (
        x: x == "kaneo"
      ) (throw "missing kaneo database name")
      config.services.postgresql.ensureDatabases;
    user =
      (lib.findFirst (
          x: x.name == "kaneo"
        ) (throw "missing kaneo database user")
        config.services.postgresql.ensureUsers).name;
    host = config.lan.dockerBridge;
  };
in {
  # Example env file: https://github.com/usekaneo/kaneo/blob/main/.env.sample
  sops.secrets = {
    "services/kaneo/auth/secret" = {};
    "services/postgres/kaneo/password" = {};
    "external/github/oauth/kaneo/client_id" = {};
    "external/github/oauth/kaneo/client_secret" = {};
    "external/postmark/streams/outbound/smtp/username" = {};
    "external/postmark/streams/outbound/smtp/password" = {};
    "external/postmark/streams/outbound/smtp/host" = {};
    "external/postmark/streams/outbound/smtp/port" = {};
  };
  sops.templates."kaneo.env".content = ''
    AUTH_SECRET=${config.sops.placeholder."services/kaneo/auth/secret"}
    SMTP_USER=${config.sops.placeholder."external/postmark/streams/outbound/smtp/username"}
    SMTP_PASSWORD=${config.sops.placeholder."external/postmark/streams/outbound/smtp/password"}
    SMTP_HOST=${config.sops.placeholder."external/postmark/streams/outbound/smtp/host"}
    SMTP_PORT=${config.sops.placeholder."external/postmark/streams/outbound/smtp/port"}
    POSTGRES_PASSWORD=${config.sops.placeholder."services/postgres/kaneo/password"}
    GITHUB_OAUTH_CLIENT_ID=${config.sops.placeholder."external/github/oauth/kaneo/client_id"}
    GITHUB_OAUTH_CLIENT_SECRET=${config.sops.placeholder."external/github/oauth/kaneo/client_secret"}
  '';

  virtualisation.oci-containers.containers.kaneo = {
    image = "ghcr.io/usekaneo/kaneo:2.22.0@sha256:362139ce143ea5f21c170d2626f654d21991bd48f51340913a54d427b4cfda2c";
    hostname = "kaneo";
    ports = ["127.0.0.1:${toString port}:5173"];
    environmentFiles = [config.sops.templates."kaneo.env".path];
    environment = {
      KANEO_CLIENT_URL = "https://kaneo.${config.domains.lab}";
      POSTGRES_DB = postgres.database;
      POSTGRES_USER = postgres.user;
      POSTGRES_HOST = postgres.host;
      SMTP_FROM = config.emails.postmark;
      SMTP_SECURE = "false";
    };
  };

  services.caddy.virtualHosts."kaneo.${config.domains.lab}" = {
    extraConfig = ''
      reverse_proxy localhost:${toString port}
    '';
  };
}
