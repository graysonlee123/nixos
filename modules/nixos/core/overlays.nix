{
  nixpkgs.overlays = [
    # Fix TeamSpeak 6 fetch; drop once merged
    # https://github.com/NixOS/nixpkgs/pull/601375
    (final: prev: {
      teamspeak6-client = prev.teamspeak6-client.overrideAttrs (old: {
        version = "6.0.0-beta5.3";
        src = prev.fetchurl {
          url = "https://web.archive.org/web/20261212135413/https://files.teamspeak-services.com/pre_releases/client/6.0.0-beta5.3/teamspeak-client.tar.xz";
          hash = "sha256-huSjPe8suSKbhvvaNLsRKYVfu76YcM6oIUGZFL83jTU=";
        };
      });
    })
  ];
}
