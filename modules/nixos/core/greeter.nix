{
  config,
  pkgs,
  ...
}: let
  c = config.lib.stylix.colors.withHashtag;
  display =
    if config.host.formFactor == "laptop"
    then config.displays.secondary # Use laptop screen always, which is configured as secondary
    else config.displays.primary;
in {
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      session.default = "Niri";
      user.default = config.users.users.gray.name;
      appearance = {
        scheme = "Synced"; # Uses palette below
        hide_logo = true;
        theme_mode = "light";
        font_family = config.stylix.fonts.sansSerif.name;
        password_style = "random";
        palette = {
          # Accent colors
          #
          # Primary: Submit button, focus outlines, dropdown selections
          # Secondary: Show password eye
          # Tertiary: Unknown
          primary = c.base09; # Should be legible on `surface`
          on_primary = c.base06;
          secondary = c.base09;
          on_secondary = c.base06;
          tertiary = c.base09;
          on_tertiary = c.base06;
          error = c.base08;
          on_error = c.base06;

          # Surfaces
          #
          # Surface: Inputs
          # Surface Variant: Main box
          surface = c.base02;
          on_surface = c.base07;
          surface_variant = c.base01;
          on_surface_variant = c.base07;

          # Misc
          outline = c.base02;
          shadow = c.base02;
          hover = c.base09;
          on_hover = c.base06;
        };
        wallpaper = {
          path = config.stylix.image;
          fill_mode = "crop";
          blur = 2 / 3;
        };
      };
      cursor = {
        theme = "Bibata-Modern-Ice"; # Ideally should match Home Manager's `home.pointerCursor.name` option
        path = "${pkgs.bibata-cursors}/share/icons";
      };
      pointer.accel_profile = "flat";

      # Only outputs to pinned display; others are turned off
      output = {
        name = "DP-1";
        refresh_rate = display.refreshRate;
        scales =
          if display.scale == null
          then 1
          else display.scale;
        use_synced_settings = false;
      };
    };
  };
}
