{
  osConfig,
  config,
  lib,
  ...
}: let
  radicaleCollections = import ../../../data/radicale-collections.nix;
in {
  sops.secrets."radicale/gray/password" = {};
  sops.secrets."calendar/inspry/url" = {};

  accounts.calendar = {
    basePath = ".calendar";
    accounts =
      (
        lib.mapAttrs' (
          name: value:
            lib.nameValuePair name {
              primary = name == "Personal";
              remote = {
                type = "caldav";
                url = "https://radicale.${osConfig.domains.lab}/gray/calendar-${lib.strings.toLower name}/";
                userName = "gray";
                passwordCommand = [
                  "/run/current-system/sw/bin/cat"
                  "${config.sops.secrets."radicale/gray/password".path}"
                ];
              };
              noctalia.enable = true;
              vdirsyncer.enable = true;
              khal = {
                enable = true;
                addresses = [osConfig.emails.personal];
                color = "#${value.color}ff";
                type = "calendar";
              };
            }
        ) (lib.filterAttrs (_: value: value.type == "calendar") radicaleCollections)
      )
      // {
        Inspry = {
          remote.type = "http";
          noctalia.enable = true;
          vdirsyncer = {
            enable = true;
            urlCommand = ["/run/current-system/sw/bin/cat" config.sops.secrets."calendar/inspry/url".path];
            collections = null;
          };
          khal = {
            enable = true;
            color = config.lib.stylix.colors.withHashtag.base0D;
            type = "calendar";
            readOnly = true;
          };
        };
      };
  };
}
