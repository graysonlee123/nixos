# Pull from (and push to) the private Attic cache on Sulaco (see services/attic.nix).
# The nix daemon authenticates via netrc rendered from sops, so no manual
# `attic login` is needed for substitution. A post-build-hook pushes every
# locally built path to the `main` cache.
{
  config,
  pkgs,
  ...
}: let
  domain = "attic.${config.domains.lab}";

  # Runs as root, synchronously, after each local build (blocks the build
  # loop while running). Never fail: a non-zero exit stops further builds.
  pushHook = pkgs.writeShellScript "attic-push-hook" ''
    export XDG_CONFIG_HOME=${dirOf (dirOf config.sops.templates."attic/config.toml".path)}
    [ -n "$OUT_PATHS" ] || exit 0
    # Skip fast when off-tailnet (any HTTP response counts as reachable).
    ${pkgs.curl}/bin/curl -s -o /dev/null --connect-timeout 3 https://${domain}/ || exit 0
    # --no-closure: only push what was just built (deps built locally get
    # their own hook run); closure walk costs seconds per derivation.
    # shellcheck disable=SC2086
    ${pkgs.coreutils}/bin/timeout 120 \
      ${pkgs.attic-client}/bin/attic push --no-closure main $OUT_PATHS \
      || echo "attic-push-hook: push failed, ignoring" >&2
    exit 0
  '';
in {
  sops = {
    secrets."attic/token".sopsFile = ../../../secrets/shared.yaml;
    templates."nix/netrc".content = ''
      machine ${domain}
      password ${config.sops.placeholder."attic/token"}
    '';
    # Rendered to /run/secrets/rendered/attic/config.toml; hook points
    # XDG_CONFIG_HOME at /run/secrets/rendered.
    templates."attic/config.toml".content = ''
      default-server = "main"

      [servers.main]
      endpoint = "https://${domain}/"
      token = "${config.sops.placeholder."attic/token"}"
    '';
  };

  nix.settings = {
    substituters = ["https://${domain}/main"];
    trusted-public-keys = ["main:dztT/nXI1TXmKrpol0zQMGrm2Jq11h7bdNmKxwff1X4="];
    netrc-file = config.sops.templates."nix/netrc".path;
    post-build-hook = pushHook;
    # Cache is Tailscale-only; don't hang when it's unreachable.
    connect-timeout = 5;
    fallback = true;
  };
}
