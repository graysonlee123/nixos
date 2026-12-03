{config, ...}: {
  sops = {
    secrets = {
      "services/vikunja-discord/webhook" = {
        sopsFile = ../../../secrets/headless.yaml;
      };
      "services/vikunja-discord/secret" = {
        sopsFile = ../../../secrets/headless.yaml;
      };
    };
    templates."vikunja-discord.env".content = ''
      DISCORD_WEBHOOK_URL=${config.sops.placeholder."services/vikunja-discord/webhook"}
      VIKUNJA_WEBHOOK_SECRET=${config.sops.placeholder."services/vikunja-discord/secret"}
    '';
  };

  services.vikunja-discord = {
    enable = true;
    vikunjaUrl = "https://vikunja.${config.domains.lab}";
    environmentFile = config.sops.templates."vikunja-discord.env".path;
  };

  # Required for local proxy
  services.vikunja.settings.outgoingrequests.allownonroutableips = true;
}
