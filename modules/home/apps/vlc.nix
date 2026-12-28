{
  # Declarative vlcrc; unlisted options use VLC defaults. Read-only, so saving
  # from VLC's Preferences dialog won't persist: change settings here instead.
  # Window size/position state stays mutable in vlc-qt-interface.conf.
  xdg.configFile."vlc/vlcrc" = {
    force = true; # replaces the file VLC wrote before this was managed
    text = ''
      [qt]
      # Don't resize the window to the video's native size; overflows small screens.
      qt-video-autoresize=0
      # Skip the first-run metadata/network privacy prompt.
      qt-privacy-ask=0
    '';
  };
}
