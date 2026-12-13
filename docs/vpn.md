# VPN

## NordVPN

As of nixpkgs v26.11, OpenVPN no longer needed; it provides `nordvpn` (https://github.com/NordSecurity/nordvpn-linux).

## Mullvad VPN

Mullvad is managed via `services.mullvad-vpn` (system daemon) and includes a GUI via `services.mullvad-vpn.gui.enable = true`.

**Local network access:**

Mullvad blocks LAN by default — leave it that way. If you need LAN access temporarily:

```bash
mullvad lan set allow   # enable
mullvad lan set block   # re-block when done
```

Note: Docker port bindings should use `127.0.0.1:PORT:PORT` (not `PORT:PORT`) so dev services stay on loopback and LAN sharing is never needed.
