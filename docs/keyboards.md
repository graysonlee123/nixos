# Keyboards and Mice

Web configurators (Via, Keychron Launcher, MelGeek Hive) talk to devices over WebHID. Use a Chromium-based browser; Firefox has no WebHID support.

## WebHID access (udev)

By default `/dev/hidraw*` nodes are `root`-only (mode `600`), so the browser can't open them and the configurator can't see the device. `modules/nixos/hardware/udev.nix` adds one rule per device that sets mode `0660`, group `users` and `TAG+="uaccess"`:

| Device                  | Vendor:Product | Configurator               |
| ----------------------- | -------------- | -------------------------- |
| Keychron M3 (wired)     | `3434:d033`    | launcher.keychron.com      |
| Keychron Link receiver  | `3434:d030`    | launcher.keychron.com      |
| MelGeek Horus (wired)   | `3854:0201`    | hive.melgeek.com           |
| MelGeek Pyramid dongle  | `3854:0302`    | hive.melgeek.com           |
| ADESS0 Smurve80 (wired) | `36b0:30e7`    | usevia.app (manual JSON)   |

### Adding a new device

1. Find the IDs (`lsusb` isn't installed; use `, lsusb` or udevadm):
   ```bash
   for d in /dev/hidraw*; do echo "$d"; udevadm info -a -n "$d" | grep -m4 -E 'ATTRS\{(idVendor|idProduct|manufacturer|product)\}'; done
   ```
2. Add a rule to `modules/nixos/hardware/udev.nix` matching the existing ones.
3. `sudo nixos-rebuild switch --flake .`, then replug the device and restart the browser.
4. Check: `stat -c '%n %a %G' /dev/hidraw*` should show `660 users` for the device.

## Via: boards without a published definition

If Via connects but logs `Fetching v2 definition failed`, permissions are fine: the board just isn't in [the-via/keyboards](https://github.com/the-via/keyboards), so Via can't download its layout. Get the JSON definition from the vendor and load it by hand.

### ADESS0 Smurve80

Not in the-via/keyboards (checked 2026-12). Definition file: `smurve80_via_6.25u_20260522.JSON` (vendored as `data/via/smurve80.json`), from the vendor's [Google Drive folder](https://drive.google.com/drive/folders/1t1XLIucRfn5DrzVH_Zt9ZV4r4R3YEpZg), linked from the [product page](https://playkeyboard.store/collections/feature-on-homepage/products/smurve80-fully-assembled).

1. Open https://usevia.app/
2. **Settings** → **Show Design tab** → enable
3. **Design** tab → **Load Draft Definition** → **Load** → select `~/.local/share/via/smurve80.json`
4. **Configure** tab → **Authorize device** → **Smurve80**

Via stores the loaded definition in browser site data; repeat step 3 after clearing site data or on a new browser profile. The browser storage can't be seeded from Nix, so the JSON itself is what's declarative.

### Vendored definitions

JSON files in `data/via/` are linked into `~/.local/share/via/` on headed hosts by `modules/home/apps/via.nix`. To add one, drop the vendor's file into `data/via/` and rebuild.

## Galaxy70

`modules/nixos/hardware/galaxy70.nix` (Nostromo) sets `hid_apple fnmode=2` so the function keys send F1–F12 by default. It is unrelated to Via/WebHID.
