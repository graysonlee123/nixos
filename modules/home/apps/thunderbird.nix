{lib, ...}: let
  radicaleCollections = import ../../../data/radicale-collections.nix;
  ofType = type: lib.filterAttrs (_: value: value.type == type) radicaleCollections;
in {
  programs.thunderbird = {
    enable = true;
    profiles.default.isDefault = true;
  };

  # Radicale calendars and address books (defined in pim/calendar.nix and
  # pim/contacts.nix) talk CalDAV/CardDAV directly to the server. Thunderbird
  # prompts for the Radicale password once and stores it.
  accounts.calendar.accounts =
    lib.mapAttrs (_: value: {
      thunderbird = {
        enable = true;
        color = "#${value.color}";
      };
    })
    (ofType "calendar");

  accounts.contact.accounts =
    lib.mapAttrs (_: _: {thunderbird.enable = true;})
    (ofType "contacts");
}
