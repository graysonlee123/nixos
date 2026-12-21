{
  config,
  pkgs,
  ...
}: let
  image = "mediacms/mediacms:latest@sha256:4f5d8fdf7028316f89c8a3ec227e3bc80c32902cf379093eed721e8d6749b3e0";
  volumes = [
    "/srv/mediacms/media/:/home/mediacms.io/mediacms/media_files"
    "/srv/mediacms/logs:/home/mediacms.io/mediacms/logs"
    "${config.sops.templates."mediacms/local_settings.py".path}:/home/mediacms.io/mediacms/deploy/docker/local_settings.py:ro"
  ];
  network = "mediacms";
  networks = [network];
  dbUser = "mediacms";
  dbName = "mediacms";
  port = 7766;
  interface = "docker-${network}";
  sharedEnv.POSTGRES_HOST = config.lan.dockerMediaCMSBridge;
  sharedEnv.POSTGRES_USER = dbUser;
  sharedEnv.POSTGRES_NAME = dbName;
  sharedEnv.POSTGRES_PORT = toString config.services.postgresql.settings.port;
  sharedEnv.REDIS_LOCATION = "redis://mediacms-redis:6379/1";
in {
  sops.secrets."services/postgres/mediacms/password".sopsFile = ../../../secrets/headless.yaml;

  sops.secrets."services/mediacms/adminUser".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/mediacms/adminEmail".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/mediacms/adminPassword".sopsFile = ../../../secrets/headless.yaml;
  sops.secrets."services/mediacms/secretKey".sopsFile = ../../../secrets/headless.yaml;

  sops.secrets."external/postmark/streams/outbound/smtp/username" = {};
  sops.secrets."external/postmark/streams/outbound/smtp/password" = {};
  sops.secrets."external/postmark/streams/outbound/smtp/host" = {};
  sops.secrets."external/postmark/streams/outbound/smtp/port" = {};

  # Mounted into every container; entrypoint copies it to cms/local_settings.py
  sops.templates."mediacms/local_settings.py".content = ''
    import os

    REGISTER_ALLOWED = False
    USERS_CAN_SELF_REGISTER = False
    UPLOAD_MAX_SIZE = 512000000  # bytes
    UPLOAD_MAX_FILES_NUMBER = 400
    ACCOUNT_EMAIL_VERIFICATION = "mandatory"
    ACCOUNT_LOGIN_ATTEMPTS_LIMIT = 4
    ACCOUNT_LOGIN_ATTEMPTS_TIMEOUT = 60
    USER_SEARCH_FIELD = "name_username_email"
    ALLOWED_MEDIA_UPLOAD_TYPES = ["video", "audio", "image"]
    NUMBER_OF_MEDIA_USER_CAN_UPLOAD = 9999
    INCLUDE_LISTING_NUMBERS = True

    DEFAULT_FROM_EMAIL = "${config.emails.postmark}"
    SERVER_EMAIL = "${config.emails.postmark}"
    EMAIL_HOST = "${config.sops.placeholder."external/postmark/streams/outbound/smtp/host"}"
    EMAIL_PORT = ${config.sops.placeholder."external/postmark/streams/outbound/smtp/port"}
    EMAIL_HOST_USER = "${config.sops.placeholder."external/postmark/streams/outbound/smtp/username"}"
    EMAIL_HOST_PASSWORD = "${config.sops.placeholder."external/postmark/streams/outbound/smtp/password"}"
    EMAIL_USE_TLS = True
    EMAIL_USE_SSL = False
    EMAIL_TIMEOUT = 10
    ADMIN_EMAIL_LIST = ["${config.sops.placeholder."services/mediacms/adminEmail"}"]

    FRONTEND_HOST = "https://clip.${config.domains.personal}"
    PORTAL_NAME = "Grayson's MediaCMS Instance"
    REDIS_LOCATION = "${sharedEnv.REDIS_LOCATION}"

    DATABASES = {
      "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": os.getenv('POSTGRES_NAME', 'mediacms'),
        "HOST": os.getenv('POSTGRES_HOST', 'db'),
        "PORT": os.getenv('POSTGRES_PORT', '5432'),
        "USER": os.getenv('POSTGRES_USER', 'mediacms'),
        "PASSWORD": os.getenv('POSTGRES_PASSWORD', 'mediacms'),
        "OPTIONS": {
          "pool": {
            "min_size": 2,
            "max_size": 8,
            "timeout": 10,
            "max_lifetime": 30 * 60,
            "max_idle": 10 * 60,
          }
        },
      }
    }

    CACHES = {
      "default": {
        "BACKEND": "django_redis.cache.RedisCache",
        "LOCATION": REDIS_LOCATION,
        "OPTIONS": {
            "CLIENT_CLASS": "django_redis.client.DefaultClient",
        },
      }
    }

    BROKER_URL = REDIS_LOCATION
    CELERY_RESULT_BACKEND = BROKER_URL
    MP4HLS_COMMAND = "/home/mediacms.io/bento4/bin/mp4hls"
    DEBUG = os.getenv('DEBUG', 'False') == 'True'
    TRUSTED_PROXIES = ["127.0.0.1"]
  '';

  sops.templates."mediacms/migrations".content = ''
    ADMIN_USER=${config.sops.placeholder."services/mediacms/adminUser"}
    ADMIN_EMAIL=${config.sops.placeholder."services/mediacms/adminEmail"}
    ADMIN_PASSWORD=${config.sops.placeholder."services/mediacms/adminPassword"}
    SECRET_KEY=${config.sops.placeholder."services/mediacms/secretKey"}
    POSTGRES_PASSWORD=${config.sops.placeholder."services/postgres/mediacms/password"}
  '';

  sops.templates."mediacms/web".content = ''
    POSTGRES_PASSWORD=${config.sops.placeholder."services/postgres/mediacms/password"}
    SECRET_KEY=${config.sops.placeholder."services/mediacms/secretKey"}
  '';

  services.postgresql.ensureDatabases = [dbName];
  services.postgresql.ensureUsers = [
    {
      name = dbUser; # A password needs to be manually created
      ensureDBOwnership = true;
    }
  ];

  # Allow through Nix Firewall
  networking.firewall.interfaces."docker-${network}".allowedTCPPorts = [config.services.postgresql.settings.port];

  # Make sure to specify host's bridge name, for firewall above
  #
  # docker network create -o com.docker.network.bridge.name=docker-${network} ${network}
  # ip -br addr
  system.activationScripts.mkMediaCMSNetwork = ''
    ${pkgs.docker}/bin/docker network inspect ${network} > /dev/null 2>&1 || ${pkgs.docker}/bin/docker network create --subnet ${config.lan.dockerMediaCMSSubnet} -o com.docker.network.bridge.name=${interface} ${network}
  '';

  virtualisation.oci-containers.containers.mediacms-redis = {
    inherit networks;
    image = "redis:latest";
    extraOptions = [
      "--health-interval=10s"
      "--health-retries=3"
      "--health-timeout=5s"
      "--health-cmd=redis-cli ping"
    ];
    hostname = "redis";
  };

  virtualisation.oci-containers.containers.mediacms-migrations = {
    inherit image networks volumes;
    cmd = ["./deploy/docker/prestart.sh"];
    dependsOn = ["mediacms-redis"];
    environment =
      sharedEnv
      // {
        ENABLE_UWSGI = "no";
        ENABLE_NGINX = "no";
        ENABLE_CELERY_SHORT = "no";
        ENABLE_CELERY_LONG = "no";
        ENABLE_CELERY_BEAT = "no";
      };
    environmentFiles = [config.sops.templates."mediacms/migrations".path];
    hostname = "mediacms-migrations";
  };

  virtualisation.oci-containers.containers.mediacms-web = {
    inherit image networks volumes;
    dependsOn = ["mediacms-migrations" "mediacms-redis"];
    environment =
      sharedEnv
      // {
        ENABLE_CELERY_BEAT = "no";
        ENABLE_CELERY_LONG = "no";
        ENABLE_CELERY_SHORT = "no";
        ENABLE_MIGRATIONS = "no";
      };
    environmentFiles = [config.sops.templates."mediacms/web".path];
    hostname = "mediacms-web";
    ports = ["127.0.0.1:${toString port}:80"];
  };

  virtualisation.oci-containers.containers.mediacms-celerybeat = {
    inherit image networks volumes;
    dependsOn = ["mediacms-redis"];
    environment =
      sharedEnv
      // {
        ENABLE_UWSGI = "no";
        ENABLE_NGINX = "no";
        ENABLE_CELERY_SHORT = "no";
        ENABLE_CELERY_LONG = "no";
        ENABLE_MIGRATIONS = "no";
      };
    environmentFiles = [config.sops.templates."mediacms/web".path];
  };

  virtualisation.oci-containers.containers.mediacms-celeryworker = {
    inherit image networks volumes;
    dependsOn = ["mediacms-migrations"];
    environment =
      sharedEnv
      // {
        ENABLE_UWSGI = "no";
        ENABLE_NGINX = "no";
        ENABLE_CELERY_BEAT = "no";
        ENABLE_MIGRATIONS = "no";
      };
    environmentFiles = [config.sops.templates."mediacms/web".path];
  };
}
