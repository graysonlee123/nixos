{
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

    # Fades over one hour, centered on sunset. Anchored to
    # wall clock time (e.g. login at sunset + 15 minutes means
    # screen will be tinted ~75%, according to time calculation).
    nightlight.enabled = true;
    nightlight.temperature_day = 6500;
    nightlight.temperature_night = 4000;

    # Wallpaper is set by Stylix
    wallpaper.enabled = true;
    wallpaper.fill_mode = "crop";

    # Based on location.address above
    weather.enabled = true;
    weather.refresh_minutes = 30;
    weather.unit = "imperial";
    weather.effects = true;
  };
}
