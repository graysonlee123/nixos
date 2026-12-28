{pkgs, ...}: {
  imports = [
    ./base.nix
    ../modules/nixos/core/greeter.nix
    ../modules/nixos/core/polkit.nix
    ../modules/nixos/core/xdg.nix
    ../modules/nixos/desktop/displays.nix
    ../modules/nixos/desktop/niri.nix
    ../modules/nixos/desktop/noctalia-shell.nix
    ../modules/nixos/desktop/thunar.nix
    ../modules/nixos/desktop/vicinae.nix
    ../modules/nixos/desktop/vlc.nix
    ../modules/nixos/gaming/gamemode.nix
    ../modules/nixos/gaming/gpu-screen-recorder.nix
    ../modules/nixos/gaming/steam.nix
    ../modules/nixos/hardware/audio.nix
    ../modules/nixos/hardware/bluetooth.nix
    ../modules/nixos/hardware/udev.nix
    ../modules/nixos/hardware/upower.nix
    ../modules/nixos/network/mullvad.nix
    ../modules/nixos/services/nordvpn.nix
    ../modules/nixos/security/1password.nix
    ../modules/nixos/security/clamav.nix
    ../modules/nixos/security/keyring.nix
    ../modules/nixos/theme/icons.nix
  ];

  environment.systemPackages = with pkgs; [
    gnome-calculator
    kdePackages.kmines
    gnome-2048
    kdePackages.kbreakout
    domino-chain
    picard
  ];
}
