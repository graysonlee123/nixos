{
  osConfig,
  config,
  lib,
  ...
}: let
  radicaleCollections = import ../../../data/radicale-collections.nix;
in {
  sops.secrets."radicale/gray/password" = {};
  accounts.calendar = {
    basePath = ".calendar";
    accounts = (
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
    );
  };
}
