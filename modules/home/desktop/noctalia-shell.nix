{
  inputs,
  config,
  osConfig,
  lib,
  pkgs,
  ...
}: let
  avatar = pkgs.fetchurl {
    url = "https://avatars.githubusercontent.com/u/40544548?ver=4";
    hash = "sha256-3kT7KvlkWKr6hOtkG+bDnbM8aQDe2TQ/NH6GamXX5II=";
  };
  mkLoginBox = output: {
    type = "login_box";
    inherit output;
    enabled = true;
    cx = 823.0;
    cy = 847.0;
    box_width = 810.0;
    box_height = 196.0;
    placement_width = 1646.0;
    placement_height = 1029.0;
    rotation = 0.0;

    settings = {
      layout = "regular";
      background_color = "surface_container";
      background_opacity = 0.88;
      background_radius = 12.0;
      center_password_text = false;
      input_opacity = 1.0;
      input_radius = 6.0;
      show_caps_lock = true;
      show_keyboard_layout = true;
      show_login_button = true;
      show_media = false;
      show_media_controls = true;
      show_password_reveal = true;
      show_session_buttons = true;
      show_unlock_hint = true;
      show_weather = true;
    };
  };

  mkAudio = output: {
    type = "fancy_audio_visualizer";
    inherit output;
    enabled = true;
    cx = 823.0;
    cy = 330.5;
    box_width = 528.0;
    box_height = 496.0;
    placement_width = 1646.0;
    placement_height = 1029.0;
    rotation = 0.0;

    settings = {
      visualization_mode = "wave";
      primary_color = "secondary";
      secondary_color = "primary";
      background = false;
      bloom_intensity = 0.8;
      fade_when_idle = true;
      inner_diameter = 0.25;
      ring_opacity = 0.5;
      rotation_speed = 0.2;
      sensitivity = 1.0;
      wave_thickness = 0.6;
    };
  };
  isLaptop = osConfig.host.formFactor.type == "laptop";
  # Desktops idle 5x longer than laptops (no battery to save).
  idleScale =
    if isLaptop
    then 1
    else 5;
  # VRAM needs a dedicated GPU; integrated GPUs report it as unavailable.
  hasDedicatedGpu = lib.elem "nvidia" osConfig.services.xserver.videoDrivers;
  barStart = ["workspaces" "divider" "tray"];

  # Noctalia can't show a bar based on content, and the lyrics plugin's state is
  # private to it. So the `lyrics` bar follows MPRIS playback instead: shown while
  # a player is Playing, hidden a few seconds after it pauses or stops.
  lyricsBarWatcher = pkgs.writeShellApplication {
    name = "noctalia-lyrics-bar";
    runtimeInputs = [pkgs.playerctl osConfig.programs.noctalia.package];
    text = ''
      # Seconds to wait after a pause or stop before hiding the bar.
      HIDE_DELAY=5

      # Process ID of the waiting "hide later" timer. Empty when no timer runs.
      hide_timer=""

      # "|| true": keep going if Noctalia isn't running yet.
      show_bar() {
        noctalia msg bar-show lyrics >/dev/null 2>&1 || true
      }

      hide_bar() {
        noctalia msg bar-hide lyrics >/dev/null 2>&1 || true
      }

      # Stop the timer before it fires, so the bar stays up.
      cancel_hide_timer() {
        if [ -n "$hide_timer" ]; then
          kill "$hide_timer" 2>/dev/null || true
          hide_timer=""
        fi
      }

      # Start a timer in the background: wait, then hide the bar.
      # "&" runs it in the background; "$!" is its process ID.
      start_hide_timer() {
        cancel_hide_timer
        (sleep "$HIDE_DELAY" && hide_bar) &
        hide_timer=$!
      }

      # Start hidden. playerctl prints the current status first, then one line
      # per change: Playing, Paused, Stopped, or empty when the player closes.
      hide_bar
      playerctl --follow status 2>/dev/null | while read -r status; do
        if [ "$status" = "Playing" ]; then
          cancel_hide_timer
          show_bar
        else
          start_hide_timer
        fi
      done
    '';
  };
in {
  # Noctalia's own HM module (replaces HM's built-in one); adds `extraPackages`.
  imports = [inputs.noctalia.homeModules.default];

  # Plugin doesn't create its output dir.
  systemd.user.tmpfiles.rules = ["d ${config.xdg.userDirs.videos}/recordings - - - -"];

  systemd.user.services.noctalia-lyrics-bar = {
    Unit = {
      Description = "Show the Noctalia lyrics bar while media plays";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Service = {
      ExecStart = lib.getExe lyricsBarWatcher;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = ["graphical-session.target"];
  };

  programs.noctalia.enable = true;
  programs.noctalia.package = osConfig.programs.noctalia.package;

  # Added to Noctalia's PATH; plugin dependencies aren't installed from manifests.
  programs.noctalia.extraPackages = [
    osConfig.programs.gpu-screen-recorder.package # screen_recorder (system module adds KMS capability wrapper)
    pkgs.slurp # screen_recorder region capture
  ];

  # Noctalia reads both; check `settings.toml` if misaligned.
  #
  # Home Manager output: ~/.config/noctalia/config.toml
  # GUI, non-declarative overrides: ~/.local/state/noctalia/settings.toml
  programs.noctalia.settings = {
    # Calendar accounts with `noctalia.enable`, as local vdir accounts (synced by
    # vdirsyncer). Home Manager's own noctalia module does this, but Noctalia's
    # module disables it, so the option alone does nothing. Account ids must be
    # lowercase; color comes from khal (`#RRGGBBAA`, trimmed to `#RRGGBB`).
    calendar = let
      calendars =
        lib.filterAttrs (
          _: account: account.noctalia.enable && account.local.type == "filesystem"
        )
        config.accounts.calendar.accounts;
    in
      lib.mkIf (calendars != {}) {
        enabled = true;
        account = lib.mapAttrs' (_: account:
          lib.nameValuePair (lib.toLower account.name) {
            inherit (account) name;
            type = "vdir";
            inherit (account.local) path;
            color =
              if account.khal.enable && account.khal.color != null
              then lib.substring 0 7 account.khal.color
              else "primary";
          })
        calendars;
      };

    # Niri backdrop
    backdrop.enabled = true;
    backdrop.blur_intensity = 0.66;
    backdrop.tint_intensity = 0.3;

    # Plugins. Replaces default sources: `official` pinned via flake input
    # (read directly, no fetch/update), `community` kept as git for the plugin store.
    plugins.enabled = ["noctalia/screen_recorder" "noctalia/lyrics"];
    plugins.source = [
      {
        name = "official";
        kind = "path";
        location = "${inputs.noctalia-plugins}";
        enabled = true;
      }
      {
        name = "community";
        kind = "git";
        location = "https://github.com/noctalia-dev/community-plugins";
        enabled = true;
      }
    ];

    # Screen recorder plugin.
    # Keybinds in modules/nixos/desktop/niri.nix. Recordings and replays share `directory`.
    plugin_settings."noctalia/screen_recorder" = {
      directory = "${config.xdg.userDirs.videos}/recordings";
      video_source = "focused"; # Focused output via KMS; no portal prompt.
      frame_rate = 60;
      video_bitrate_mode = "vbr";
      video_quality = "very_high";
      # Separate tracks: 1 = system audio, 2 = mic.
      audio_source = "custom";
      custom_audio_sources = "default_output,default_input";
      audio_codec = "opus";
      replay_enabled = true;
      replay_duration = 30;
      replay_storage = "ram";
    };

    # Bluetooth
    bluetooth.connect_when_enabled = true;
    bluetooth.connection_notifications = true;

    # Laptop:  3:00 lock, 5:00 screen off,  7:00 suspend
    # Desktop: 5x longer: 15:00 lock, 25:00 screen off, 35:00 suspend
    idle.behavior_order = ["lock" "screen-off" "suspend"];
    idle.pre_action_fade_seconds = 0;
    idle.behavior.lock.timeout = idleScale * 180;
    idle.behavior.lock.action = "lock";
    idle.behavior.lock.enabled = true;
    idle.behavior.screen-off.timeout = idleScale * (180 + 120);
    idle.behavior.screen-off.action = "screen_off";
    idle.behavior.screen-off.enabled = true;
    idle.behavior.suspend.timeout = idleScale * (180 + 120 + 120);
    idle.behavior.suspend.action = "lock_and_suspend";
    idle.behavior.suspend.enabled = true;

    # Location
    location.auto_locate = false;
    location.address = "Atlanta, GA";

    # Lock screen
    lockscreen.enabled = true;
    lockscreen.blurred_desktop = true;
    lockscreen.transition = ["crt"];
    lockscreen.blur_intensity = 0.66;

    # Lock screen widgets
    lockscreen_widgets.enabled = true;
    # Listed widgets render in this order; keep in sync with lockscreen_widgets.widget.*.
    lockscreen_widgets.widget_order = ["login-primary" "login-secondary" "audio-primary" "audio-secondary"];

    # One login box + audio visualizer per display (widgets are bound to one output).
    # Noctalia auto-creates `lockscreen-login-box@<output>`
    # (persisted to settings.toml) for any output lacking a login_box widget.
    # TODO: Coordinates captured on eDP-1 (1646x1029 logical); verify on other outputs.
    lockscreen_widgets.widget."login-primary" = mkLoginBox osConfig.displays.primary.id;
    lockscreen_widgets.widget."login-secondary" = mkLoginBox osConfig.displays.secondary.id;

    lockscreen_widgets.widget."audio-primary" = mkAudio osConfig.displays.primary.id;
    lockscreen_widgets.widget."audio-secondary" = mkAudio osConfig.displays.secondary.id;

    # Fades over one hour, centered on sunset. Anchored to
    # wall clock time (e.g. login at sunset + 15 minutes means
    # screen will be tinted ~75%, according to time calculation).
    nightlight.enabled = true;
    nightlight.temperature_day = 6500;
    nightlight.temperature_night = 4000;

    # Notifications
    notification.keep_dismissed_in_history = false;
    notification.history_retention_hours = 12;
    notification.max_visible = 6;

    # Claude Code "waiting for input" pings (via Ghostty): toast only, no sound or history.
    notification.filter.claude-code = {
      enabled = true;
      match_content = "^Claude Code$";
      show_toast = true;
      play_sound = false;
      save_history = false;
    };

    # Tidal Hi-Fi: same treatment. allow_permanent = false gives toasts that ask
    # never to expire the default timeout, so they always auto-dismiss.
    notification.filter.tidal = {
      enabled = true;
      match = "tidal"; # substring of app name / desktop entry
      show_toast = true;
      play_sound = false;
      save_history = false;
      allow_permanent = false;
    };

    # Bar
    bar.order = ["default" "lyrics"];
    bar.default.position = "top";
    bar.default.margin_ends = 16;
    bar.default.padding = 14;
    bar.default.widget_spacing = 6;
    # Layout system:
    #   start  = what's running: workspaces | tray
    #   center = hub: control center | clock | weather
    #   end    = system, info -> controls -> exit:
    #            health | connections | levels | alerts | session (corner anchor)
    # Rarely-clicked toggles live in control center shortcuts, not the bar.
    bar.default.start = barStart;
    bar.default.center = ["control-center" "divider" "clock" "divider" "weather"];
    bar.default.end =
      # Health
      ["cpu" "temp" "ram"]
      ++ lib.optionals hasDedicatedGpu ["vram"]
      ++ ["disk" "divider"]
      # Connections
      ++ ["network"]
      ++ lib.optionals isLaptop ["bluetooth"]
      ++ ["divider"]
      # Levels
      ++ ["volume"]
      ++ lib.optionals isLaptop ["brightness" "battery"]
      ++ ["divider"]
      # Alerts / activity
      ++ ["notifications" "screen-recorder" "divider"]
      ++ ["session"];

    # Control center Home shortcuts (max 6). Settings window: Mod+Comma (niri).
    control_center.shortcuts = map (type: {inherit type;}) [
      "power_profile"
      "nightlight"
      "caffeine"
      "notification" # Do Not Disturb
      "wallpaper"
      "screen_recorder" # Left: record, right: replay buffer
    ];
    bar.default.thickness = 34;
    bar.default.background_opacity = 0.66;
    bar.default.radius_top_left = 0;
    bar.default.radius_top_right = 0;
    bar.default.radius_bottom_left = 12;
    bar.default.radius_bottom_right = 12;
    bar.default.dead_zone.actions.left = "panel-toggle control-center";
    bar.default.dead_zone.actions.right = "panel-toggle control-center notifications";

    # Lyrics bar: bottom of the primary output, media + lyrics. Shown and hidden
    # by lyricsBarWatcher; bar-hide on a bar without auto-hide also frees its
    # reserved space.
    bar.lyrics.position = "bottom";
    bar.lyrics.enabled = false;
    bar.lyrics.monitor.primary = {
      match = osConfig.displays.primary.id;
      enabled = true;
    };
    bar.lyrics.start = ["media"];
    bar.lyrics.center = ["lyrics"];
    bar.lyrics.end = [];
    bar.lyrics.margin_ends = 16;
    bar.lyrics.padding = 14;
    bar.lyrics.thickness = 34;
    bar.lyrics.background_opacity = 0.66;
    bar.lyrics.radius_top_left = 12;
    bar.lyrics.radius_top_right = 12;
    bar.lyrics.radius_bottom_left = 0;
    bar.lyrics.radius_bottom_right = 0;

    # Widgets
    widget.audio_visualizer.show_wave = true;
    widget.control-center.glyph = "home";
    widget.session.glyph = "power";
    widget.clock.format = "{:%a %m/%d/%Y} {:%H:%M:%S}"; # e.g. Mon 12/28/2026 16:04:38
    widget.media.hide_when_no_media = true;
    widget.media.max_length = 300; # default 220

    widget.cpu.type = "sysmon";
    widget.cpu.stat = "cpu_usage";
    widget.cpu.show_value = false;

    widget.disk.type = "sysmon";
    widget.disk.stat = "disk_used_pct";
    widget.disk.path = "/";
    widget.disk.show_value = false;

    widget.divider.type = "text";
    widget.divider.text = " | ";
    widget.divider.color = "outline_variant"; # subdued separator

    widget.ram.type = "sysmon";
    widget.ram.stat = "ram_used";
    widget.ram.show_value = false;

    widget.vram.type = "sysmon";
    widget.vram.stat = "gpu_vram";
    widget.vram.show_value = false;

    widget.temp.type = "sysmon";
    widget.temp.stat = "cpu_temp";
    widget.temp.show_value = false;

    widget.screen-recorder.type = "noctalia/screen_recorder:recorder";

    # Synced lyrics for the active MPRIS player. Online lookups send track
    # metadata to Deezer/MusicBrainz/lyrics providers. Lives alone in the
    # center of the lyrics bar, so it can be wider.
    widget.lyrics = {
      type = "noctalia/lyrics:bar";
      auto_size = true;
      max_width = 800;
      hide_when_idle = true;
      hide_when_no_lyrics = true;
    };

    widget.network.show_label = false;

    # Levels: icon only, percentage on hover.
    widget.volume.peek = true;
    widget.brightness.peek = true;
    widget.battery.display_mode = "glyph";
    widget.battery.peek = true;

    # Disable clipboard (handled by Vicinae).
    shell.clipboard_enabled = false;

    # Screenshots + annotations
    shell.screenshot.annotate = true;
    shell.screenshot.format = "png";
    shell.screenshot.freeze_screen = true;
    shell.screenshot.save_to_file = true;
    shell.screenshot.directory = "/tmp";
    shell.screenshot.filename_pattern = "screenshot_%Y%m%d_%H%M%S";

    # Window switcher
    shell.window_switcher.style = "grid";
    shell.window_switcher.mru = true;
    shell.window_switcher.show_all_outputs = false;

    # Round corners on OLED Corbelan
    shell.screen_corners.enabled = osConfig.networking.hostName == "corbelan";
    shell.screen_corners.size = 32;

    # Miscellaneous appearance
    shell.avatar_path = avatar;
    shell.corner_radius_scale = 1.5;
    shell.panel.transparency_mode = "glass"; # Control center must be floating
    shell.panel.control_center_placement = "floating";
    shell.panel.session_placement = "floating";
    shell.panel.wallpaper_placement = "floating";

    # Auto mode: Stylix doesn't supply a light mode palette.
    theme.mode = "dark";

    # Wallpaper image is set by Stylix
    wallpaper.enabled = true;
    wallpaper.fill_mode = "crop";
    wallpaper.transition = ["crt"];
    wallpaper.transition_on_startup = true;

    # Based on location.address above
    weather.enabled = true;
    weather.refresh_minutes = 30;
    weather.unit = "imperial";
    weather.effects = true;
  };
}
