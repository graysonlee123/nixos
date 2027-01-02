# Gaming

For the performance overlay, see [mangohud.md](mangohud.md).

## Minecraft (via Prism Launcher)

Prism Launcher is installed via nixpkgs.

### Streaming audio via Vesktop

Minecraft runs on the JVM, so its PipeWire audio stream is registered as `java` with no application name. Vesktop filters unnamed streams and won't show it as an audio source.

Fix: in the Prism Launcher instance settings, add this environment variable:

```
PIPEWIRE_PROPS=application.name=Minecraft
```

After relaunching, Minecraft will appear as "Minecraft" in Vesktop's audio source picker.

### Mic cuts out when streaming

Vesktop auto-switches input/output devices when a new audio source appears (e.g. the Minecraft stream). Fix: set input and output devices explicitly in Vesktop's Voice & Video settings instead of using "Default".

## Gamescope (Steam Game Scaling)

Gamescope is a micro-compositor for scaling games. Key flags:

- `-w` / `-h` — game (inner) resolution
- `-W` / `-H` — output (display) resolution
- `-S` / `--scaler` — scaling mode: `auto`, `integer`, `fit`, `fill`, `stretch`
- `-F` / `--filter` — upscale filter: `linear`, `nearest`, `fsr`, `nis`, `pixel`
- `--force-grab-cursor` — helps contain cursor on multi-monitor setups

### Nostromo (2560x1440)

Standard template (native res, no scaling):

```
gamescope -w 2560 -h 1440 -W 2560 -H 1440 -r 177 --fullscreen --adaptive-sync --force-grab-cursor --mangoapp -- %command%
```

VRR on DP-1 is always on in Niri (`displays.primary.variableRefreshRate` in `hosts/nostromo/configuration.nix`). On-demand via window rule didn't work: many games' gamescope windows have no app-id.

Works with: Potato Please, Leaf It Alone, RV There Yet.

#### Known issue: nested Wayland backend stalls

When nested in niri, gamescope 3.17 auto-selects its Wayland backend (`xdg_backend`). On Nostromo this can stall frame delivery: the game only updates when the mouse moves, with ladder-like vertical bar artifacts. VRR on or off makes no difference. The journal shows repeated:

```
[gamescope] [Error] xdg_backend: Compositor released us but we were not acquired. Oh no.
```

Workarounds: add `--backend sdl` to the gamescope command, or drop gamescope for that game.

### Corbelan (2880x1800)

For integer scaling, the game resolution must divide evenly into the output resolution. Common clean ratios for 1800p:

| Game height | Scale factor | Notes                       |
| ----------- | ------------ | --------------------------- |
| 900         | 2x           | Good default for most games |
| 600         | 3x           | Ideal for old 800x600 games |
| 450         | 4x           | Very low res                |

General template:

```
gamescope -w <game_w> -h <game_h> -W 2880 -H 1800 -S integer -F nearest --fullscreen -- %command%
```

If integer scaling doesn't work (game res doesn't divide evenly), use `fit` + `fsr`:

```
gamescope -w <game_w> -h <game_h> -W 2880 -H 1800 -S fit -F fsr --fullscreen -- %command%
```

### PEAK

Hit the gamescope stall above. Runs without gamescope, using the DX12 launch option ("Play PEAK using DX12"):

```
gamemoderun mangohud %command%
```

### Peggle Deluxe (800x600)

Peggle doesn't run on DXVK (no `DXVK_HUD`), so it already uses WineD3D (OpenGL) and `PROTON_USE_WINED3D=1` isn't needed. Gamescope frame caps (`-r`, `--framerate-limit`) and `DXVK_FRAME_RATE` don't throttle it: lower caps just drop frames and stutter. Leave it uncapped (native ~100fps) and let VRR handle it.

```
gamescope -w 800 -h 600 -W 2560 -H 1440 -f -F nis --sharpness 18 -S fit --force-grab-cursor --mangoapp -- %command%
```

### Noita

Set Steam's launch option to:

```
gamescope -f -w 2560 -h 1440 --force-grab-cursor --mangoapp -- %command%
```

### Terraria

Set Steam's launch option to:

```
SDL_VIDEO_WAYLAND_SCALE_TO_DISPLAY=1 SDL_VIDEODRIVER=wayland %command%
```

### Valheim

Set Steam's launch option to:

```
MANGOHUD_CONFIG=read_cfg,fps_limit=60 gamemoderun mangohud %command%
```

Or if you're modding manually, e.g. by following the steps on the [Arch wiki](https://wiki.archlinux.org/title/Valheim), drop mods into the `/steamapps/common/Valheim/BepInEx/plugins/` folder (mods can be found and downloaded from https://thunderstore.io/c/valheim/). Then, set launch option to:

```
MANGOHUD_CONFIG=read_cfg,fps_limit=60 gamemoderun mangohud ./start_game_bepinex.sh %command%
```

`MANGOHUD_CONFIG` caps FPS at 60 for this game only; `read_cfg` keeps the normal config loaded (without it, only the env var options apply).

### RV There Yet

Change "Selected Launch Option" to "Play with DirectX11" (frozen rendering fix).

### Deadlock

Set Steam's launch option to:

```
gamemoderun %command%
```

GameScope isn't needed.

### Control Ultimate Edition

Set Steam's launch option to:

```
MANGOHUD_CONFIG="read_cfg,fps_limit=177" gamemoderun mangohud %command%
```

In-game settings, under Options → Display:

- Monitor → Display Mode: Fullscreen
- Monitor → Resolution: 2560x1440
- Monitor → NVIDIA DLSS: On
- Monitor → VSync: Off
- Quality → Quality Preset: Custom
- Quality → Far Object Detail (LOD): High
- Quality → Texture Resolution: High
- Quality → Texture Filtering: High
- Quality → Shadow Resolution: Low
- Quality → Shadow Filtering: Medium
- Quality → Volumetric Lighting: Medium
- Quality → Foliage Quality: Medium
- Quality → SSAO: On
- Quality → Screen Space Reflections Quality: Medium
- Quality → Global Reflections: High
- Quality → Post-Processing Quality: Auto
- Quality → MSAA: Off
- Ray Tracing → Ray Tracing Preset: Off
