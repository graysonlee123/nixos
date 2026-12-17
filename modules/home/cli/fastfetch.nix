{lib, ...}: {
  # Compact layout: Ghostty opens at 1/3 width (~46 cols), so logo sits on
  # top and every line stays narrow enough to survive niri's initial resize.
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        source = "nixos_small";
        position = "top";
        padding.top = 1;
      };
      display.separator = "  ";
      modules = [
        "title"
        "separator"
        {
          type = "os";
          key = "os    ";
          format = "{pretty-name}";
        }
        {
          type = "kernel";
          key = "kernel";
          format = "{release}";
        }
        {
          type = "uptime";
          key = "uptime";
        }
        {
          type = "packages";
          key = "pkgs  ";
          format = "{all}";
        }
        {
          type = "wm";
          key = "wm    ";
          format = "{pretty-name}";
        }
        {
          type = "terminal";
          key = "term  ";
          format = "{pretty-name}";
        }
        {
          type = "cpu";
          key = "cpu   ";
          format = "{name} ({cores-logical})";
        }
        {
          type = "gpu";
          key = "gpu   ";
          format = "{name}";
        }
        {
          type = "memory";
          key = "mem   ";
        }
        {
          type = "disk";
          key = "disk  ";
          folders = "/";
          format = "{size-used} / {size-total} ({size-percentage})";
        }
        {
          type = "localip";
          key = "ip    ";
          defaultRouteOnly = true;
          format = "{ipv4}";
        }
        {
          type = "battery";
          key = "batt  ";
          format = "{capacity} {status}";
        }
        "break"
        "colors"
      ];
    };
  };

  # Run once per terminal; exported flag skips nested shells, CLAUDECODE skips Claude Code
  programs.zsh.initContent = lib.mkOrder 1500 ''
    if [[ -o interactive && -z $CLAUDECODE && -z $FASTFETCH_SHOWN ]]; then
      export FASTFETCH_SHOWN=1
      fastfetch
    fi
  '';
}
