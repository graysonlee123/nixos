{
  pkgs,
  pkgs-unstable,
  ...
}: {
  # Luciole: Noctalia's file manager (https://github.com/noctalia-dev/luciole).
  # Handles archives itself; folder/archive MIME defaults in modules/home/system/xdg.nix.
  home.packages = [pkgs-unstable.luciole];

  # Noctalia writes its palette to ~/.config/luciole/colors.toml; Luciole reloads live.
  programs.noctalia.settings.theme.templates = {
    enable_builtin_templates = true;
    builtin_ids = ["luciole"];
  };

  # Read-only, so Luciole's settings UI can't save changes; edit here instead.
  # Check with `luciole config validate ~/.config/luciole/settings.toml`.
  # chooser_* only apply if Luciole is the file chooser portal (GTK is, see niri.nix).
  xdg.configFile."luciole/settings.toml" = {
    force = true; # replaces the file Luciole wrote before this was managed
    source = (pkgs.formats.toml {}).generate "luciole-settings.toml" {
      schema_version = 1;
      browser = {
        always_show_full_path = true;
        always_show_tab_bar = false;
        background_opacity = 0.66;
        chooser_show_hidden = true;
        chooser_start_folder = "last";
        chooser_view_mode = "miller";
        show_group_column = true;
        show_hidden = true;
        show_owner_column = true;
        show_permissions_column = true;
        show_preview = false;
        view_mode = "miller";
      };
    };
  };
}
