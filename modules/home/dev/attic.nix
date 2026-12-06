# Attic CLI, pre-logged-in to the Sulaco cache via sops (replaces `attic login`).
# Usage: attic push main <store-path>
{
  osConfig,
  config,
  pkgs,
  ...
}: {
  home.packages = [pkgs.attic-client];

  sops = {
    secrets."attic/token".sopsFile = ../../../secrets/shared.yaml;
    templates."attic/config.toml" = {
      path = "${config.xdg.configHome}/attic/config.toml";
      content = ''
        default-server = "main"

        [servers.main]
        endpoint = "https://attic.${osConfig.domains.lab}/"
        token = "${config.sops.placeholder."attic/token"}"
      '';
    };
  };
}
