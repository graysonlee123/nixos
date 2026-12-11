{config, ...}: {
  sops = {
    defaultSopsFile = ../../../secrets/headless.yaml;
    defaultSopsFormat = "yaml";
    age.keyFile = "${config.users.users.gray.home}/.config/sops/age/keys.txt";
    # Host SSH keys aren't recipients; skip importing them
    age.sshKeyPaths = [];
    gnupg.sshKeyPaths = [];
  };

  # Keep here so headed hosts can access the secret
  sops.secrets."restic/ggantek-archives/password" = {
    sopsFile = ../../../secrets/shared.yaml;
    owner = config.users.users.gray.name;
  };
}
