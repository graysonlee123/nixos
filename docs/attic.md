# Attic

Private Nix binary cache on Sulaco. All hosts pull from it; any host can push to it. No manual `attic login` needed anywhere.

## How it works

```
                      Tailscale only (*.lab CNAME)
nix-daemon (root) --netrc--> Caddy (attic.lab.ggantek.net) --> atticd 127.0.0.1:8100
attic CLI (gray) --config.toml--^                                 |-- PostgreSQL DB `atticd` (metadata)
                                                                  '-- /var/lib/private/atticd/storage (NARs)
```

- **Server**: `atticd` in monolithic mode on Sulaco, behind Caddy. Cache name `main`.
- **Pull**: nix daemon queries `https://attic.lab.ggantek.net/main` as a substituter, authenticating with a netrc rendered from sops. Cache is private (unauthenticated requests get 401).
- **Push (auto)**: `nix.settings.post-build-hook` runs `attic push --no-closure main $OUT_PATHS` as root after every local build, using `/run/secrets/rendered/attic/config.toml`. 120s timeout, failures ignored. Paths on cache.nixos.org are skipped by attic.
- **Push (manual)**: `attic` CLI, pre-configured from sops as server `main`.
- **Priority**: cache.nixos.org (priority 40) is checked before attic (41), so attic only serves paths upstream lacks.
- **Off-tailnet**: `connect-timeout = 5` + `fallback = true`, so an unreachable cache costs a few seconds, not a hang.

## Secrets

| sops key                | File                    | Used by                              |
| ----------------------- | ----------------------- | ------------------------------------ |
| `services/atticd/token` | `secrets/headless.yaml` | atticd JWT signing key (server only) |
| `attic/token`           | `secrets/shared.yaml`   | Client JWT, pull + push on `main`    |

`attic/token` is rendered twice:

- System: `/run/secrets/rendered/nix/netrc` (root), set as `nix.settings.netrc-file`
- System: `/run/secrets/rendered/attic/config.toml` (root), used by post-build-hook
- Home Manager: `~/.config/attic/config.toml` (gray, `0400`)

## Requirements

- Host on Tailscale (cache not reachable from LAN-only or public).
- Host's age key can decrypt `secrets/shared.yaml` (see `.sops.yaml`).
- `attic/token` must grant `--pull main --push main`.
- `trusted-public-keys` in `attic-cache.nix` must match the `main` cache's signing key (`attic cache info main`).

## Server setup

### Signing key

JWT signing key lives in sops at `services/atticd/token` and reaches atticd as `ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64`. It must be a base64-encoded PKCS1 RSA key, on one line:

```shell
sops set secrets/headless.yaml '["services"]["atticd"]["token"]' \
  "\"$(openssl genrsa -traditional 4096 | base64 -w0)\""
```

A raw PEM value fails with `RS256 cannot be decoded: Base64Error(InvalidByte(0, 45))`. Rotating this key invalidates every issued token.

### Tokens

Mint on Sulaco (atticd keeps no copy, save the output):

```shell
sudo atticd-atticadm make-token \
  --sub <name> \
  --validity 1y \
  --create-cache '*' \
  --configure-cache '*' \
  --destroy-cache '*' \
  --push '*' --pull '*' \
  --delete '*'
```

Then store it for clients:

```shell
sops set secrets/shared.yaml '["attic"]["token"]' '"<token>"'
```

Rebuild every host to re-render the netrc and CLI config.

### Storage

- NARs: `/var/lib/private/atticd/storage` (DynamicUser; `/var/lib/atticd` is a symlink)
- Metadata: PostgreSQL DB `atticd`, peer auth via `/run/postgresql`
- GC: every 12h, default retention 6 months

## Usage

```shell
# Push a build result
attic push main ./result

# Push a host's system closure
attic push main /run/current-system

# Cache info (incl. public key)
attic cache info main
```

## Gotchas

- **Hook blocks builds**: post-build-hook is synchronous; big outputs pause the build loop while uploading. Off-tailnet, a 3s curl probe skips the push.

- **First switch on a host**: netrc doesn't exist until activation, so that rebuild gets 401s from attic and falls back to upstream. Harmless; later rebuilds use the cache.
- **Token expiry**: tokens minted with `--validity 1y`. When expired, pulls silently fall back to upstream and pushes fail with 401. Mint a new one and update `attic/token`.
- **Public key mismatch**: if `trusted-public-keys` doesn't match, nix ignores attic's paths (signature check fails) and falls back to upstream.
