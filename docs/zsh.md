# Zsh

Login shell on all hosts. Configured through Home Manager, with no plugin manager (no oh-my-zsh).

## Configuration

- `modules/nixos/core/zsh.nix`: enables zsh system-wide
- `modules/nixos/core/user.nix`: sets zsh as `gray`'s login shell
- `modules/home/cli/zsh.nix`: plugins, history, aliases, keybinds
- `modules/home/desktop/ghostty.nix`: Ghostty-side key remaps (headed hosts)

## Plugins

Enabled through Home Manager options in `zsh.nix`:

- **zsh-autosuggestions**: shows a grey suggestion from history. Press Right/End to accept it.
- **zsh-syntax-highlighting**: colors commands as you type (red means the command wasn't found).
- **zsh-history-substring-search**: Up/Down search history for lines containing what you've typed. The match is highlighted purple (found) or red (no more matches). A `line-pre-redraw` hook in `zsh.nix` clears that highlight on any other key. Without it, the highlight lingers and stretches over newly typed text.
- **Completion**: `enableCompletion` (runs compinit).

Shell integrations from other modules in the base profile: starship (prompt), fzf (Ctrl+R, Ctrl+T, Alt+C), zoxide (`z`), direnv + nix-direnv, yazi (`y`), and nix-index (command-not-found). Ghostty shell integration is on for headed hosts.

## How keybinds work

Two programs handle every keypress:

1. **Ghostty** (the terminal) turns the key into a code and sends it.
2. **zsh** looks the code up in its keymap and runs the matching action.

Letters send themselves. Special keys send escape sequences, written with `^[` for Escape and `^X` for Ctrl+X:

| Key | Code |
|---|---|
| Home | `^[[H` |
| End | `^[[F` |
| Ctrl+Delete | `^[[3;5~` |
| Alt+Left | `^[[1;3D` |

If a code isn't in zsh's keymap, the key does nothing, or zsh eats part of the code and prints the rest (e.g. `5~`).

`bindkey "<code>" <action>` adds an entry. Home/End each get three codes because terminals send different variants depending on mode (`^[[H`, `^[OH`, `^[[1~`).

### Why these aren't set by default

zsh ships with a mostly empty keymap because codes vary by terminal. On most distros, a default `/etc/zshrc` or oh-my-zsh fills it in. NixOS and Home Manager don't, so the binds live in this repo.

## Custom keybinds

Set in `zsh.nix` (`initContent`) unless noted.

| Key | Action |
|---|---|
| Home / End | Start / end of line |
| Delete | Delete character under cursor |
| Ctrl+Left / Ctrl+Right | Back / forward one word |
| Alt+Left / Alt+Right | Back / forward one word |
| Ctrl+Backspace | Delete word left (see below) |
| Ctrl+Delete | Delete word right |
| Shift+Tab | Go back through the completion menu |
| Up / Down | History substring search |
| Ctrl+X Ctrl+E | Open the command in `$EDITOR` (vim); save and quit to run it |

### Ctrl+Backspace

Ghostty sends `^?` for both Backspace and Ctrl+Backspace, so zsh can't tell them apart. `ghostty.nix` remaps Ctrl+Backspace to send `^W`, which zsh (and bash, readline, vim insert mode) already treats as "delete word left":

```nix
settings.keybind = ["ctrl+backspace=text:\\x17"];
```

`zsh.nix` also binds `^H` to delete word left, because some other terminals (e.g. VS Code's) send `^H` for Ctrl+Backspace.

## Useful built-in keys

These work by default in zsh's emacs keymap:

| Key | Action |
|---|---|
| Ctrl+A / Ctrl+E | Start / end of line |
| Ctrl+U | Clear whole line |
| Ctrl+W / Alt+Backspace | Delete word left |
| Alt+. | Insert last argument of previous command |
| Ctrl+R | Fuzzy history search (fzf) |
| Ctrl+T | Fuzzy file picker (fzf) |
| Alt+C | Fuzzy cd (fzf) |

## Adding a keybind

1. Find the code: at the prompt, press **Ctrl+V** and then the key. Ctrl+V (`quoted-insert`) prints the next key's raw code instead of running it.
2. If it prints `^?` or the same code as another key, the terminal isn't sending a distinct code. Remap it in `ghostty.nix` first.
3. Add `bindkey "<code>" <action>` to `initContent` in `zsh.nix`. List actions with `zle -la`.
4. Rebuild, then open a new shell or run `exec zsh`. zsh only reads its config at startup.

Check what a code is bound to: `bindkey "<code>"`. List all binds: `bindkey`.

## Troubleshooting

- **Bind doesn't work after rebuild**: the shell started before the rebuild. Open a new tab or run `exec zsh`.
- **Ghostty change doesn't apply**: Ghostty stays running in the background. Reload its config with Ctrl+Shift+, or run `systemctl --user restart app-com.mitchellh.ghostty.service`.
