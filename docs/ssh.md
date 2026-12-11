# SSH Configuration

User SSH Configuration file (`~/.ssh/config`) is managed by `modules/home/system/ssh.nix`.

- Each entry in `users/gray.nix` requires a private key in a sops file under `ssh/keys/<entry_name>` (a leading `*.` is stripped, e.g. `*.pressable.com` → `ssh/keys/pressable.com`). The file is set per entry via `sopsFile`: `github.com`, `sulaco`, and `sulaco.local` use `secrets/shared.yaml`; everything else defaults to `secrets/headed.yaml`.
- Public keys are not sensitive and therefore defined inline.
- Private keys are decrypted by sops-nix at activation and placed into `~/.ssh/<name>` with mode 0600 (see `modules/home/system/ssh.nix`; `modules/home/system/sops.nix` only sets the default sops file and age key).

## Host blocks

**`sulaco`, `sulaco.local`**:

Used to SSH/SFTP into Sulaco. Use `sulaco` for TailScale path, `sulaco.local` for LAN.

**`*.ssh.wpengine.net`**:

SSH only (no SFTP) for an environment.

```shell
ssh <environment>@<environment>.ssh.wpengine.net
```
