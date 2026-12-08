{
  config,
  osConfig,
  pkgs,
  ...
}: let
  brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
  niri = "${osConfig.programs.niri.package}/bin/niri";
  swaylock = "${config.programs.swaylock.package}/bin/swaylock";
  loginctl = "${pkgs.systemd}/bin/loginctl";
  pidof = "${pkgs.procps}/bin/pidof";
  systemctl = "${pkgs.systemd}/bin/systemctl";

  monitorsOff = "${niri} msg action power-off-monitors";
  monitorsOn = "${niri} msg action power-on-monitors";
in {
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "${pidof} swaylock || ${swaylock}";
        # Lock directly w/o grace: grace timer is monotonic, so it survives
        # suspend and a keypress on resume would unlock.
        before_sleep_cmd = "${pidof} swaylock || ${swaylock} -f --grace 0";
        # 3 = hold sleep inhibitor until session-lock is actually up.
        inhibit_sleep = 3;
        after_sleep_cmd = monitorsOn;
      };

      # Laptop: short timeouts, dim first, suspend at the end.
      # Desktop: much longer timeouts, no dim (no backlight), never suspend.
      listener =
        if (osConfig.host.formFactor.type == "laptop")
        then [
          {
            timeout = 150;
            on-timeout = "${brightnessctl} -s set 10%";
            on-resume = "${brightnessctl} -r";
          }
          {
            timeout = 300;
            on-timeout = "${loginctl} lock-session";
          }
          {
            timeout = 330;
            on-timeout = monitorsOff;
            on-resume = monitorsOn;
          }
          {
            timeout = 900;
            on-timeout = "${systemctl} suspend";
          }
        ]
        else [
          {
            timeout = 1800;
            on-timeout = "${loginctl} lock-session";
          }
          {
            timeout = 2700;
            on-timeout = monitorsOff;
            on-resume = monitorsOn;
          }
        ];
    };
  };
}
