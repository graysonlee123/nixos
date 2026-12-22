{
  lib,
  config,
  pkgs,
  ...
}: let
  port = 5232;
  secret = "services/radicale/gray/password";

  # Read-only feed for public calendars, served through Cloudflare Tunnel.
  # Caddy injects the "public" user's credentials, so subscribers need none.
  publicPort = 5233;
  publicHost = "cal.${config.domains.personal}";
  publicSecrets = {
    password = "services/radicale/public/password"; # bcrypt hash
    authorization = "services/radicale/public/authorization"; # base64 "public:<password>"
  };
  collectionPath = "/var/lib/radicale/collections/collection-root/gray";
  collections = config.services.radicale.collections;
  collectionList =
    lib.mapAttrsToList (_: value: {
      name = value.name;
      color = value.color;
      type = value.type;
      public = value.public;
    })
    collections;
  slug = collection: lib.strings.toLower collection.name;
  publicCollections = lib.filter (c: c.public) collectionList;
  hasPublic = publicCollections != [];

  # First matching section wins, so the public rules come before the owner rules.
  rightsFile = pkgs.writeText "radicale-rights" (
    lib.concatMapStrings (c: ''
      [public-${slug c}]
      user: public
      collection: gray/calendar-${slug c}
      permissions: r

    '')
    publicCollections
    + ''
      [public-deny]
      user: public
      collection: .*
      permissions:

      [root]
      user: .+
      collection:
      permissions: R

      [principal]
      user: .+
      collection: {user}
      permissions: RW

      [collections]
      user: .+
      collection: {user}/[^/]+
      permissions: rw
    ''
  );
  collectionDir = collection: "${collectionPath}/${collection.type}-${lib.strings.toLower collection.name}";
  mkRadicalePropsFile = collection:
    builtins.toFile "${collection.type}-${lib.strings.toLower collection.name}-props" (
      builtins.toJSON (
        if collection.type == "calendar"
        then {
          "C:supported-calendar-component-set" = "VEVENT";
          "D:displayname" = collection.name;
          "ICAL:calendar-color" = "#${collection.color}ff";
          "ICAL:calendar-order" = "0";
          "tag" = "VCALENDAR";
        }
        else {
          "D:displayname" = collection.name;
          "{http://inf-it.com/ns/ab/}addressbook-color" = "#${collection.color}ff";
          "tag" = "VADDRESSBOOK";
        }
      )
    );
in {
  options = {
    services.radicale.collections = lib.mkOption {
      description = "Radicale collections.";
      default = {};
      type = lib.types.attrsOf (
        lib.types.submodule (
          {name, ...}: {
            options = {
              name = lib.mkOption {
                description = "Collection name. Set to attribute name by default.";
                type = lib.types.str;
                readOnly = true;
              };
              color = lib.mkOption {
                description = "Collection color.";
                default = "ffffff";
                type = lib.types.strMatching "[0-9a-fA-F]{6}";
              };
              type = lib.mkOption {
                description = "Collection type.";
                type = lib.types.enum [
                  "calendar"
                  "contacts"
                ];
              };
              public = lib.mkOption {
                description = "Publish a read-only feed of this calendar at https://cal.<personal domain>/<name>.ics.";
                default = false;
                type = lib.types.bool;
              };
            };

            config = {inherit name;};
          }
        )
      );
    };
  };

  config = {
    services.radicale = {
      enable = true;
      settings = {
        server = {
          hosts = ["0.0.0.0:${toString port}"];
        };
        auth = {
          type = "htpasswd";
          htpasswd_filename = config.sops.templates.radicale.path;
          htpasswd_encryption = "bcrypt";
        };
        rights = {
          type = "from_file";
          file = toString rightsFile;
        };
      };
    };

    assertions = [
      {
        assertion = lib.all (c: c.type == "calendar") publicCollections;
        message = "services.radicale.collections: only calendars can be public.";
      }
    ];

    systemd.tmpfiles.rules =
      map (
        collection: "d ${collectionDir collection} 0750 radicale radicale -"
      )
      collectionList;

    systemd.services.radicale.preStart = builtins.concatStringsSep "\n" (
      map (
        collection: "cp ${mkRadicalePropsFile collection} ${collectionDir collection}/.Radicale.props"
      )
      collectionList
    );

    sops = {
      secrets.${secret} = {};
      secrets.${publicSecrets.password} = {};
      secrets.${publicSecrets.authorization} = {};
      templates."radicale" = {
        owner = "radicale";
        path = "/etc/radicale/htpasswd";
        content = ''
          gray:${config.sops.placeholder.${secret}}
          public:${config.sops.placeholder.${publicSecrets.password}}
        '';
      };
      templates."caddy-radicale-public.env".content = ''
        RADICALE_PUBLIC_AUTHORIZATION=${config.sops.placeholder.${publicSecrets.authorization}}
      '';
    };

    systemd.services.caddy.serviceConfig.EnvironmentFile = lib.mkIf hasPublic [
      config.sops.templates."caddy-radicale-public.env".path
    ];

    services.cloudflared.tunnels."${config.domains.personal}-sulaco".ingress = lib.mkIf hasPublic {
      ${publicHost} = "http://127.0.0.1:${toString publicPort}";
    };

    services.caddy.virtualHosts = {
      "radicale.${config.domains.lab}" = {
        extraConfig = ''
          reverse_proxy localhost:${toString port}
        '';
      };
      # Plain HTTP on loopback; TLS terminates at Cloudflare. Only GET/HEAD of
      # /<name>.ics reaches Radicale, rewritten to the collection path.
      "http://:${toString publicPort}" = lib.mkIf hasPublic {
        extraConfig = ''
          bind 127.0.0.1
          ${lib.concatMapStrings (c: ''
              @${slug c} {
                method GET HEAD
                path /${slug c}.ics
              }
              handle @${slug c} {
                rewrite * /gray/calendar-${slug c}/
                reverse_proxy localhost:${toString port} {
                  header_up Authorization "Basic {env.RADICALE_PUBLIC_AUTHORIZATION}"
                  header_up -Cookie
                }
              }
            '')
            publicCollections}
          handle {
            respond 404
          }
        '';
      };
    };
  };
}
