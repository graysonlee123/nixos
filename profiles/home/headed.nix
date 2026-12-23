{
  osConfig,
  pkgs,
  lib,
  ...
}: {
  imports = [
    ./base.nix
    ../../modules/home/apps/chromium.nix
    ../../modules/home/apps/dolphin-emu.nix
    ../../modules/home/apps/gpu-screen-recorder.nix
    ../../modules/home/apps/mangohud.nix
    ../../modules/home/apps/thunderbird.nix
    ../../modules/home/apps/vesktop.nix
    ../../modules/home/apps/via.nix
    ../../modules/home/cli/lftp.nix
    ../../modules/home/cli/radioboat.nix
    ../../modules/home/desktop/batsignal.nix
    ../../modules/home/desktop/cursor.nix
    ../../modules/home/desktop/ghostty.nix
    ../../modules/home/desktop/gtk.nix
    ../../modules/home/desktop/hypridle.nix
    ../../modules/home/desktop/imv.nix
    ../../modules/home/desktop/mako.nix
    ../../modules/home/desktop/screenshots.nix
    ../../modules/home/desktop/swaylock.nix
    ../../modules/home/desktop/thunar.nix
    ../../modules/home/desktop/vicinae.nix
    ../../modules/home/desktop/waybar.nix
    ../../modules/home/desktop/weather.nix
    ../../modules/home/dev/composer.nix
    ../../modules/home/dev/vscode.nix
    ../../modules/home/dev/wordpress-source.nix
    ../../modules/home/pim/calendar.nix
    ../../modules/home/pim/contacts.nix
    ../../modules/home/pim/khal.nix
    ../../modules/home/pim/khard.nix
    ../../modules/home/pim/vdirsyncer.nix
    ../../modules/home/system/age.nix
    ../../modules/home/system/syncthing.nix
    ../../modules/home/system/xdg.nix
  ];

  home.packages = with pkgs;
    [
      _2048-in-terminal
      alsa-utils
      asciiquarium
      bibata-cursors
      crawl
      gimp
      filezilla
      grim
      jdk25
      phpstorm
      libnotify
      mullvad-browser
      mycli
      # mycli in v26.11 was failing, add back after https://github.com/NixOS/nixpkgs/issues/600446
      nethack
      nodejs_24
      nvtopPackages.full
      obsidian
      openlogi
      pavucontrol
      pgadmin4-desktopmode
      (php.withExtensions ({
        enabled,
        all,
      }:
        enabled ++ [all.xdebug]))
      phpPackages.composer
      playerctl
      pnpm
      prismlauncher
      python3
      qalculate-gtk
      r2modman
      scc
      serie
      signal-desktop
      slurp
      teamspeak6-client
      (tidal-hifi.overrideAttrs (old: {
        postFixup =
          (old.postFixup or "")
          + ''
            wrapProgram $out/bin/tidal-hifi --add-flags "--no-sandbox"
          '';
      }))
      typescript-language-server
      waylyrics
      wf-recorder
      wiremix
      wl-clipboard
      (wp-cli.override {
        php = php;
        phpIniFile = writeText "php.ini" (builtins.readFile "${php}/etc/php.ini");
      })
    ]
    ++ lib.optionals (osConfig.host.formFactor.type == "laptop") [
      brightnessctl
      impala
    ];
}
