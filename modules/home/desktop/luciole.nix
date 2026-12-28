{pkgs-unstable, ...}: {
  # Luciole: Noctalia's file manager (https://github.com/noctalia-dev/luciole).
  # Handles archives itself; folder/archive MIME defaults in modules/home/system/xdg.nix.
  home.packages = [pkgs-unstable.luciole];

  # Noctalia writes its palette to ~/.config/luciole/colors.toml; Luciole reloads live.
  programs.noctalia.settings.theme.templates = {
    enable_builtin_templates = true;
    builtin_ids = ["luciole"];
  };
}
