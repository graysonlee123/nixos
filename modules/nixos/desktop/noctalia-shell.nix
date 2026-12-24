{
  # Profile tuner, required by Noctalia
  services.tuned.enable = true;

  # Cachix
  nix.settings.extra-substituters = ["https://noctalia.cachix.org"];
  nix.settings.extra-trusted-public-keys = ["noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="];

  programs.noctalia.enable = true;
  programs.noctalia = {
    recommendedServices.enable = true;
    systemd.enable = true;
  };
}
