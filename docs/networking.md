# Networking

Network stack per host. Shared pieces come from `profiles/base.nix` (all hosts) and `profiles/headed.nix` (Corbelan, Nostromo).

## Shared

| Layer     | Module                                 | Notes                                                                |
| --------- | -------------------------------------- | -------------------------------------------------------------------- |
| Hostname  | `modules/nixos/network/networking.nix` | From `host.name`                                                     |
| IPv6      | `modules/nixos/network/networking.nix` | Disabled (`networking.enableIPv6 = false`)                           |
| Firewall  | `modules/nixos/network/networking.nix` | NixOS firewall (iptables). Opens Syncthing (22000/TCP, 21027/UDP) on all hosts; Xdebug (9003/TCP) on headed hosts |
| SSH       | `modules/nixos/network/openssh.nix`    | `services.openssh`; see [ssh.md](./ssh.md)                           |
| Tailscale | `modules/nixos/network/tailscale.nix`  | Mesh overlay (`tailscale0`). Headless auto-auths via `/etc/secrets/tailscale_key`; headed hosts auth manually (`sudo tailscale up`) |
| Mullvad   | `modules/nixos/network/mullvad.nix`    | Headed only. Blocks LAN by default; see [vpn.md](./vpn.md)           |
| Resolver  | NixOS default                          | `resolvconf` writes `/etc/resolv.conf`; `systemd-resolved` is off    |

Static device data (MACs, LAN/Tailscale IPs), gateway and default DNS live in `data/lan.nix` (exposed as `config.lan`).

## LAN topology

```
WAN <-- Router (192.168.86.1, gateway only, DHCP relay)
            |
            +-- Sulaco (192.168.86.2, static) -- AdGuard Home: DHCP + DNS for LAN
            +-- Nostromo (DHCP from AGH)
            +-- Corbelan (DHCP from AGH when home)
            +-- other devices (DHCP from AGH)
```

Details: [adguardhome.md](./adguardhome.md).

## Corbelan (Laptop)

| Layer        | Config                                                                    |
| ------------ | ------------------------------------------------------------------------- |
| Link manager | **NetworkManager** (default wpa_supplicant backend)                       |
| UI           | Noctalia network widget, `nmtui`                                         |
| Addressing   | NM internal DHCP client (lease from AGH on Sulaco when home)              |
| DNS          | NM writes DHCP-provided DNS via `resolvconf`                              |
| Config       | `hosts/corbelan/configuration.nix`                                        |

MAC: `networking.networkmanager.wifi.macAddress = "permanent"`. Keep it: AdGuard Home identifies Corbelan by its permanent MAC (`data/lan.nix`).

WiFi chip: MediaTek MT7925 (`mt7925e`).

History: ran standalone iwd + Impala until 2026-12. NM's iwd backend had forgotten Impala-saved networks on failed connects; switched to plain NM (wpa_supplicant) so Noctalia's widget works. Don't reintroduce iwd/Impala alongside NM.

```bash
nmcli device wifi list          # scan
nmcli device wifi connect SSID --ask
nmcli connection show           # saved networks
journalctl -u NetworkManager -b # logs
```

## Nostromo (Desktop)

| Layer        | Config                                                          |
| ------------ | --------------------------------------------------------------- |
| Link manager | **NetworkManager** (default wpa_supplicant backend, wired use)  |
| UI           | `nmtui`                                                         |
| Addressing   | NM internal DHCP client (lease from AGH on Sulaco)              |
| DNS          | NM writes DHCP-provided DNS (Sulaco/AGH) via `resolvconf`       |
| Config       | `hosts/nostromo/configuration.nix` (`networking.networkmanager.enable`) |

User `gray` is in the `networkmanager` group (`modules/nixos/core/user.nix`, only when NM enabled).

```bash
nmcli device status
nmcli connection show
journalctl -u NetworkManager -b
```

## Sulaco (Server)

| Layer        | Config                                                                     |
| ------------ | -------------------------------------------------------------------------- |
| Link manager | NixOS scripted networking (no NM, no networkd)                             |
| Addressing   | Static `192.168.86.2/24` on `enp2s0` (`host.staticIP`, `host.networkInterface`); `useDHCP = false` |
| Gateway      | `192.168.86.1` (`config.lan.gateway`)                                      |
| DNS          | Nameservers: `127.0.0.1` + `9.9.9.9` fallback (`adguardhome.nix`), overriding the `mkDefault` `config.lan.dns` from `networking.nix` |
| LAN services | AdGuard Home: DNS (53) and DHCP (67/68) on `enp2s0`                        |
| Ingress      | Caddy on 80/443, TLS via Cloudflare DNS-01, `*.lab.ggantek.net`            |
| Firewall     | PostgreSQL only on `docker0`; DNS/DHCP only on `enp2s0`; game/service ports per [sulaco.md](./sulaco.md) |
| Config       | `hosts/sulaco/configuration.nix`, static block in `modules/nixos/network/networking.nix`, `modules/nixos/services/{adguardhome,caddy}.nix` |

Full port map: [sulaco.md](./sulaco.md).

```bash
ip addr show enp2s0
cat /etc/resolv.conf
journalctl -u adguardhome -b
```
