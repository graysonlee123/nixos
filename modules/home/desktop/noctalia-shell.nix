{
  config,
  lib,
  ...
}: {
  programs.noctalia.enable = true;

  # Noctalia reads both; check `settings.toml` if misaligned.
  #
  # Home Manager output: ~/.config/noctalia/config.toml
  # GUI, non-declarative overrides: ~/.local/state/noctalia/settings.toml
  programs.noctalia.settings = {
    backdrop.enabled = true;
    backdrop.blur_intensity = 0.66;
    backdrop.tint_intensity = 0.3;

    location.auto_locate = false;
    location.address = "Atlanta, GA";

    wallpaper.enabled = true;
    wallpaper.fill_mode = "crop";
    wallpaper.default.path = config.stylix.image;

    weather.enabled = true;
    weather.refresh_minutes = 30;
    weather.unit = "imperial";
    weather.effects = true;
  };
}
