# Pull from the private Attic cache on Sulaco (see services/attic.nix).
# The nix daemon authenticates via netrc rendered from sops, so no manual
# `attic login` is needed for substitution.
{config, ...}: let
  domain = "attic.${config.domains.lab}";
in {
  sops = {
    secrets."attic/token".sopsFile = ../../../secrets/shared.yaml;
    templates."nix/netrc".content = ''
      machine ${domain}
      password ${config.sops.placeholder."attic/token"}
    '';
  };

  nix.settings = {
    substituters = ["https://${domain}/main"];
    trusted-public-keys = ["lab:ee5uFisZDpqd0+pZZOkFVTQ4ODh4RNdFVCKJGcvmoxs="];
    netrc-file = config.sops.templates."nix/netrc".path;
    # Cache is Tailscale-only; don't hang when it's unreachable.
    connect-timeout = 5;
    fallback = true;
  };
}
