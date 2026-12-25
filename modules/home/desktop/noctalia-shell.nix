{
  programs.noctalia.enable = true;

  # Noctalia reads both; check `settings.toml` if misaligned.
  #
  # Home Manager output: ~/.config/noctalia/config.toml
  # GUI, non-declarative overrides: ~/.local/state/noctalia/settings.toml
  programs.noctalia.settings = {
    # Niri backdrop
    backdrop.enabled = true;
    backdrop.blur_intensity = 0.66;
    backdrop.tint_intensity = 0.3;

    # Bluetooth
    bluetooth.connect_when_enabled = true;
    bluetooth.connection_notifications = true;

    # Location
    location.auto_locate = false;
    location.address = "Atlanta, GA";

    # Lock screen
    lockscreen.enabled = true;
    lockscreen.blurred_desktop = true;
    lockscreen.transition = ["crt"];
    lockscreen.blur_intensity = 0.66;

    # 3:00: Lock session
    # 5:00: Turn screen off
    # 7:00: Suspend system
    idle.behavior_order = ["lock" "screen-off" "suspend"];
    idle.pre_action_fade_seconds = 0;
    idle.behavior.lock.timeout = 180;
    idle.behavior.lock.action = "lock";
    idle.behavior.lock.enabled = true;
    idle.behavior.screen-off.timeout = 180 + 120;
    idle.behavior.screen-off.action = "screen_off";
    idle.behavior.screen-off.enabled = true;
    idle.behavior.suspend.timeout = 180 + 120 + 120;
    idle.behavior.suspend.action = "lock_and_suspend";
    idle.behavior.suspend.enable = true;

    # Fades over one hour, centered on sunset. Anchored to
    # wall clock time (e.g. login at sunset + 15 minutes means
    # screen will be tinted ~75%, according to time calculation).
    nightlight.enabled = true;
    nightlight.temperature_day = 6500;
    nightlight.temperature_night = 4000;

    # Auto mode: Stylix doesn't supply a light mode palette.
    theme.mode = "dark";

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
