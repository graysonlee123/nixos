# Vesktop

Configured in `modules/home/apps/vesktop.nix`. Screenshare issues: see [vesktop-screenshare.md](vesktop-screenshare.md).

## Keybinds

Voice controls are niri binds that call Vesktop's CLI (`modules/nixos/desktop/niri.nix`), so they work while Vesktop is unfocused:

| Bind | Action |
|------|--------|
| `Mod+Ctrl+M` | `vesktop --run-shortcut toggleMute` |
| `Mod+Ctrl+D` | `vesktop --run-shortcut toggleDeafen` |

`--run-shortcut` hands the action to the running instance. If Vesktop isn't running, it prints `Vesktop is not running, so --run-shortcut has no effect` and exits 1; it never launches Vesktop.

Actions (`vesktop --help` lists them): `toggleMute`, `toggleDeafen`, `toggleVAD` (Voice Activity <-> Push to Talk), `toggleCamera`, `toggleStreamerMode`, `disconnectFromVoiceChannel`, `pushToTalk`, `pushToTalkPriority`, `pushToMute`, `vadPriority`, `navigateBack`, `navigateForward`.

Hold actions take `:down` / `:up` (e.g. `pushToTalk:down`). niri binds fire on press only, so push to talk can't be bound in niri.

Lower-latency alternative to the CLI (skips starting Electron): the line-based socket at `$XDG_RUNTIME_DIR/vesktop.sock`. Send `run-shortcut <action>` per line, get `ok` or `error: <reason>` back:

```bash
echo "run-shortcut toggleMute" | socat - UNIX-CONNECT:$XDG_RUNTIME_DIR/vesktop.sock
```

## Issue: white screen on launch

Window opens, stays blank white. No errors in `journalctl --user`; launching from a terminal shows only `EROFS` noise (see Notes).

### Cause

Stale Vencord build in `~/.config/vesktop/sessionData/vencordFiles/` (files dated months old). Vesktop loads these downloaded files over the Nix-bundled Vencord; an old build no longer works with current Discord and the renderer never draws.

Ruled out while debugging:

- GPU: `vesktop --disable-gpu` still white
- Chromium caches (`Cache`, `Code Cache`, `GPUCache`, `Dawn*`, `Service Worker`)
- Storage (`Local Storage`, `IndexedDB`, `Session Storage`, `blob_storage`)
- Read-only Home Manager settings files

### Fix

Quit Vesktop, move the downloaded files aside, relaunch. Vesktop fetches a fresh build; login is kept.

```bash
mv ~/.config/vesktop/sessionData/vencordFiles ~/.cache/vencordFiles.bak
vesktop
```

Delete the backup once it works.

### Debugging tips

- Test against a throwaway profile without touching the real one:
  ```bash
  cp -aL ~/.config/vesktop /tmp/vtest
  VENCORD_USER_DATA_DIR=/tmp/vtest vesktop
  ```
  Remove dirs from `/tmp/vtest` to bisect. A fully empty `VENCORD_USER_DATA_DIR` that renders confirms the problem is profile state.
- Kill Vesktop with `pkill -f '[v]esktop-1.6.5'` (bracket stops the pattern matching the calling shell).

### Notes

- `autoUpdate = true` (Vencord) didn't replace the stale build on its own; reason unknown.
- `Failed to write renderer settings Error: EROFS ... settings/settings.json` repeats in the log. Vencord tries to write its settings, which Home Manager links read-only from the store. Harmless.
