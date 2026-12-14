{ pkgs, ... }: {
  home.packages = [
    # Required so that Electron apps (Obsidian) can call `gio trash`.
    pkgs.glib
  ];
}

