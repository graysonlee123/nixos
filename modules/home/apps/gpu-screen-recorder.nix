{
  config,
  osConfig,
  lib,
  pkgs,
  ...
}: let
  replayDir = "${config.xdg.userDirs.videos}/replays";
  recordingDir = "${config.xdg.userDirs.videos}/recordings";
  unit = "gpu-screen-recorder-replay";
  notify = "${pkgs.libnotify}/bin/notify-send -a gsr";
  # Marks a regular recording in progress; gsr doesn't report start itself.
  recordingFlag = "$XDG_RUNTIME_DIR/gsr-recording";
  # Called by gsr after each save with file path ($1) and type ($2).
  onSave = pkgs.writeShellScript "gsr-on-save" ''
    case "$2" in
      regular)
        rm -f "${recordingFlag}"
        ${notify} "Recording saved" "$1" ;;
      *)
        ${notify} "Replay saved" "$1" ;;
    esac
  '';
  # SIGUSR1 to main PID only: pkill -f also hit gsr-kms-server (killing capture).
  save = pkgs.writeShellScriptBin "gsr-save" ''
    systemctl --user kill -s SIGUSR1 --kill-whom=main ${unit} \
      || ${notify} "Replay buffer not running"
  '';
  # SIGRTMIN starts/stops a regular recording alongside the replay buffer.
  record = pkgs.writeShellScriptBin "gsr-record" ''
    if ! systemctl --user kill -s SIGRTMIN --kill-whom=main ${unit}; then
      ${notify} "Replay buffer not running"
    elif [ -e "${recordingFlag}" ]; then
      rm -f "${recordingFlag}"
    else
      touch "${recordingFlag}"
      ${notify} "Recording started"
    fi
  '';
  toggle = pkgs.writeShellScriptBin "gsr-toggle" ''
    # Drop presses while a toggle is in flight; they used to queue up behind
    # a slow stop and all fire at once.
    exec 9>"$XDG_RUNTIME_DIR/gsr-toggle.lock"
    ${pkgs.util-linux}/bin/flock -n 9 || exit 0

    if systemctl --user is-active -q ${unit}; then
      systemctl --user stop ${unit}
      ${notify} "Replay buffer stopped"
    else
      systemctl --user reset-failed ${unit} 2>/dev/null
      systemctl --user start ${unit}
      # gsr fails a moment after launch (e.g. no kms), so check before notifying.
      sleep 1
      if systemctl --user is-active -q ${unit}; then
        ${notify} "Replay buffer started"
      else
        ${notify} -u critical "Replay buffer failed" "journalctl --user -u ${unit}"
      fi
    fi
  '';
in {
  # Replay buffer: keeps last 60s in RAM, Mod+X dumps to disk.
  # Mod+Shift+X starts/stops a regular recording on the same capture; Mod+Ctrl+X
  # toggles the buffer. Binds live in modules/nixos/desktop/niri.nix.
  home.packages = [save record toggle];

  # Auto-starts on desktop only; laptop toggles manually to save battery.
  systemd.user.services.${unit} = {
    Unit = {
      Description = "GPU Screen Recorder replay buffer";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };
    Service = {
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${replayDir} ${recordingDir}";
      # Fresh process has no recording running.
      ExecStopPost = "${pkgs.coreutils}/bin/rm -f %t/gsr-recording";
      ExecStart = lib.concatStringsSep " " [
        "${lib.getExe pkgs.gpu-screen-recorder}"
        "-w ${
          if (osConfig.host.formFactor.type == "laptop")
          then "screen"
          else osConfig.displays.primary.id
        }"
        "-f 60"
        "-r 60"
        "-c mp4"
        "-k auto"
        "-q very_high"
        "-a default_output|default_input" # game + mic mixed into one track
        "-ac opus"
        "-sc ${onSave}"
        "-o ${replayDir}"
        "-ro ${recordingDir}"
      ];
      KillSignal = "SIGINT";
      # Default 90s; a wedged gsr made toggling look dead while stopping.
      TimeoutStopSec = 5;
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = lib.optionals (osConfig.host.formFactor.type != "laptop") ["graphical-session.target"];
  };
}
