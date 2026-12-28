{
  config,
  lib,
  ...
}: {
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    defaultKeymap = "emacs";
    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
      extended = true;
    };
    autosuggestion.enable = true;
    historySubstringSearch.enable = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      "open" = "xdg-open";
      "cl" = "claude";
      "clc" = "claude -c";
      "clr" = "claude -r";
      "lzd" = "lazydocker";
      "lzg" = "lazygit";
      "pn" = "pnpm";
      "rb" = "radioboat";
      "dcd" = "docker compose down";
      "dcu" = "docker compose up";
      "dcud" = "docker compose up -d";
      "dclf" = "docker compose logs --follow";
      "snrs" = "sudo nixos-rebuild switch --flake ~/repos/me/nixos";
      "snrt" = "sudo nixos-rebuild test --flake ~/repos/me/nixos";
      "lftpi" = "lftp -e 'set ssl:verify-certificate no'";
    };
    initContent =
      ''
        # Home/End: CSI, SS3 (app mode), and vt-style variants
        bindkey "^[[H" beginning-of-line
        bindkey "^[OH" beginning-of-line
        bindkey "^[[1~" beginning-of-line
        bindkey "^[[F" end-of-line
        bindkey "^[OF" end-of-line
        bindkey "^[[4~" end-of-line
        bindkey "^[[3~" delete-char
        bindkey "^H" backward-kill-word      # Ctrl+Backspace
        bindkey "^[[3;5~" kill-word          # Ctrl+Delete
        bindkey "^[[Z" reverse-menu-complete # Shift+Tab
        bindkey "^[[1;5C" forward-word
        bindkey "^[[1;5D" backward-word
        bindkey "^[[1;3C" forward-word       # Alt+Right
        bindkey "^[[1;3D" backward-word      # Alt+Left
        # Ctrl+X Ctrl+E: edit command in $EDITOR
        autoload -Uz edit-command-line
        zle -N edit-command-line
        bindkey "^X^E" edit-command-line
        bindkey "''${key[Up]}" history-substring-search-up
        bindkey "''${key[Down]}" history-substring-search-down

        # history-substring-search leaves its highlight until the next search,
        # and zsh stretches it over newly typed text. Drop it on any other key.
        _hss_clear_highlight() {
          [[ $LASTWIDGET == history-substring-search-* ]] && return
          region_highlight=( "''${(@)region_highlight:#*memo=history-substring-search*}" )
        }
        autoload -Uz add-zle-hook-widget
        add-zle-hook-widget line-pre-redraw _hss_clear_highlight
      ''
      + lib.optionalString config.programs.khal.enable ''
        eval "$(_KHAL_COMPLETE=zsh_source khal)"
      '';
  };
}
