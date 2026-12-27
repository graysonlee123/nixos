{
  inputs,
  pkgs,
  ...
}: {
  # Profile tuner, required by Noctalia
  services.tuned.enable = true;

  # Cachix
  nix.settings.extra-substituters = ["https://noctalia.cachix.org"];
  nix.settings.extra-trusted-public-keys = ["noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="];

  # Noctalia itself
  programs.noctalia.enable = true;
  programs.noctalia.package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
  programs.noctalia.recommendedServices.enable = true;
}
