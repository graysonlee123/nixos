{
  osConfig,
  pkgs,
  ...
}: {
  imports = [
    ../../modules/home/cli/btop.nix
    ../../modules/home/cli/fastfetch.nix
    ../../modules/home/cli/direnv.nix
    ../../modules/home/cli/fzf.nix
    ../../modules/home/cli/lazydocker.nix
    ../../modules/home/cli/lazygit.nix
    ../../modules/home/cli/pgcli.nix
    ../../modules/home/cli/ripgrep.nix
    ../../modules/home/cli/starship.nix
    ../../modules/home/cli/tealdeer.nix
    ../../modules/home/cli/vim.nix
    ../../modules/home/cli/yazi.nix
    ../../modules/home/cli/zoxide.nix
    ../../modules/home/cli/zsh.nix
    ../../modules/home/dev/attic.nix
    ../../modules/home/dev/claude-code.nix
    ../../modules/home/dev/git.nix
    ../../modules/home/dev/glib.nix
    ../../modules/home/dev/go.nix
    ../../modules/home/dev/comma.nix
    ../../modules/home/system/environment-variables.nix
    ../../modules/home/system/sops.nix
    ../../modules/home/system/ssh.nix
    ../../modules/home/system/trash.nix
  ];

  home.stateVersion = "25.11";
  fonts.fontconfig.enable = osConfig.host.formFactor.type != "server";

  home.packages = with pkgs; [
    alejandra
    bandwhich
    bat
    ddev
    dig
    dive
    docker
    dust
    ffmpeg
    gh
    git-crypt
    glow
    httpie
    httpie-desktop
    imagemagick
    jq
    kdePackages.kdenlive
    nix-tree
    nixd
    nixfmt
    nload
    pwgen
    rclone
    restic
    speedtest-cli
    thokr
    traceroute
    trash-cli
    tree
    trufflehog
    unzip
    yt-dlp
    zip
  ];
}
