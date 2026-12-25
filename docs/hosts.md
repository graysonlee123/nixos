# Host-Specific Configurations

Network stack per host: [networking.md](./networking.md).

## Corbelan (Laptop)

- **CPU**: AMD
- **Graphics**: Integrated AMD (Radeon)
- **Font Size**: Smaller font size for teeny Hi-DPI laptop display
- **Fingerprint Reader**: Enabled via fprintd (`modules/nixos/hardware/fingerprint.nix`). Works for sudo, TTY login, and the ly greeter.

**Fingerprint enrollment** (first-time setup or re-enrollment):

```bash
sudo fprintd-enroll $USER
```

**Verify enrollment:**

```bash
sudo fprintd-verify $USER
```

### Power Management

`tuned` manages power profiles (enabled in `modules/nixos/desktop/noctalia-shell.nix`). `ppdSupport` runs `tuned-ppd`, which serves the power-profiles-daemon D-Bus API, so Noctalia's power profile widget switches tuned profiles. `power-profiles-daemon` itself is off (conflicts with tuned).

```bash
# Active tuned profile / list profiles
tuned-adm active
tuned-adm list

# Profile as seen via the PPD D-Bus API (what Noctalia uses)
busctl get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile

# Check current EPP
cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference

# Check current frequency across all cores
cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq
```

## Sulaco (Home Server)

- **Role**: Always-on headless server: LAN DNS/DHCP, self-hosted services, game servers
- **Management**: Fully managed by this repo (`hosts/sulaco/configuration.nix` imports `profiles/headless.nix`). Containers run via NixOS `virtualisation.oci-containers`.
- **Syncthing**: Native NixOS service (`modules/nixos/services/syncthing.nix`)
- **Ports**: See [sulaco.md](./sulaco.md)

## Nostromo (Desktop)

- **CPU**: Intel
- **Graphics**: NVIDIA with open-source drivers
- **GPU Configuration**:
  - `hardware.nvidia.open = true`
  - `hardware.nvidia.modesetting.enable = true`
- **Chromium green screen on videos**: Disable `chrome://flags/#disable-accelerated-video-decode` (set to Disabled). NVIDIA + Wayland hardware video decode causes green frames on some video content.
