# Omarchy Workstation

One repository for this machine's user configuration and provisioning scripts.

## Layout

```text
stow/                  GNU Stow source packages for home-directory configuration
packages/<name>/       Per-package install.sh and optional uninstall.sh
runners/               GitHub Actions self-hosted runner install/uninstall
scripts/bootstrap.sh   Curated workstation setup sequence
scripts/verify.sh      Static verification; never runs installers
scripts/config/        Dotfile, Hyprland, and editor configuration tasks
scripts/system/        System maintenance tasks
config/                Configuration assets used by scripts
```

## Setup

Run the curated setup sequence:

```bash
./scripts/bootstrap.sh
```

Install one package directly:

```bash
./packages/zed/install.sh
```

Or use the interactive package selectors:

```bash
./install.sh
./uninstall.sh
```

They list available packages and accept selections such as `1 2 4`, `2-5`, a mixed list such as `1 3-5 9`, `a` for all, or `q` to quit.

```bash
./install.sh --list
./install.sh --all --dry-run
./uninstall.sh --dry-run
```

`--dry-run` prints selected package scripts without running them.

Apply all Stow-managed configuration:

```bash
./scripts/config/install-dotfiles.sh
```

Stow links the selected application configs into `$HOME` without folding whole
runtime directories such as `~/.config/zed` into the repository.
Agent instructions and skills are managed in `~/hq` (`~/hq/scripts/link.sh`).
VS Code and VSCodium extension manifests live beside their package installers;
the installers restore the latest available version of each listed extension.
Claude Code settings in `config/claude/settings.json` are merged into
`~/.claude/settings.json` by `packages/claude/install.sh`, which also installs
the listed plugins and registers the fff and Pencil MCP servers. Keys not in
the shared file, such as `autoMode`, stay local to the machine.
`packages/modern-web-guidance/install.sh` installs only the CLI. Its agent
skill is a separate step: run `modern-web-guidance install` once per machine.

## Safe verification

Static verification checks shell syntax, repository layout, Stow package presence, and every bootstrap path. It does not invoke installers, modify configuration, install packages, or call the network.

```bash
./scripts/verify.sh
# or
./scripts/bootstrap.sh --check
```

## Local secrets

Never commit API tokens, passwords, or private keys. Fish secrets belong in
`~/.config/fish/conf.d/secrets.fish`, which is intentionally not managed by
Stow and is ignored if accidentally copied into this repository.

## Temporary WARP connectivity workaround

Applied on `dennispc` on 2026-11-05. NetworkManager's connectivity probe binds
directly to Wi-Fi and times out while Cloudflare WARP is connected, causing a
false "limited internet access" warning even when internet access works.

Disable only this computer's NetworkManager connectivity probe:

```bash
busctl set-property org.freedesktop.NetworkManager \
  /org/freedesktop/NetworkManager org.freedesktop.NetworkManager \
  ConnectivityCheckEnabled b false
```

NetworkManager persists this setting in
`/var/lib/NetworkManager/NetworkManager-intern.conf`; it survives restarts.
This is a local setting, not installed by this repository's bootstrap scripts.
WARP stays enabled for Aplyk's private services. No `aplyk-infra` code changes
are needed. The temporary `ping.omacom.io` exclusion was removed from the
shared `aplyk-team` default WARP profile.

Tradeoff: NetworkManager no longer detects internet outages or captive portals;
its connected status does not prove internet access. WARP's own connectivity
checks remain enabled. On public Wi-Fi, a portal may need to be opened manually.

Check the local setting and WARP status:

```bash
busctl get-property org.freedesktop.NetworkManager \
  /org/freedesktop/NetworkManager org.freedesktop.NetworkManager \
  ConnectivityCheckEnabled
warp-cli status
```

The property should read `b false`. To undo the workaround after implementing
a permanent fix, re-enable the probe and rerun it:

```bash
busctl set-property org.freedesktop.NetworkManager \
  /org/freedesktop/NetworkManager org.freedesktop.NetworkManager \
  ConnectivityCheckEnabled b true
nmcli networking connectivity check
```

## 1Password-backed secrets

The scripts default to the `Personal` vault. Override it with `OP_VAULT`; item
names can be overridden with `OP_SHELL_SECRETS_ITEM` and
`OP_PROJECT_SECRETS_DOCUMENT`.

Create a 1Password item named `Workstation Shell Secrets` with password fields
named `OPENCODE_API_KEY`, `NEURALWATT_API_KEY`, `CLOUDFLARE_TUNNEL_TOKEN`,
and `GITHUB_RELEASES_TOKEN`, then generate the ignored local Fish file.
`GITHUB_RELEASES_TOKEN` is used only by package installers; GitHub CLI uses its
own keyring credentials:

```bash
./scripts/config/restore-shell-secrets.sh
```

Back up the complete local `~/.config/projects` directory as one 1Password
Document, creating it on the first run and updating it afterward:

```bash
./scripts/config/backup-project-secrets.sh
```

Restore that archive on a new machine. Any existing directory is moved to a
timestamped backup before extraction:

```bash
./scripts/config/restore-project-secrets.sh
```

Android signing keys should also have a second encrypted offline backup.

## Self-hosted GitHub Actions runners

Install and register a runner (token comes from GitHub → Settings → Actions → Runners):

```bash
./runners/install.sh --url https://github.com/OWNER/REPO --token AAAA
```

By default this installs into `~/.local/share/actions-runner` and enables a systemd service so the runner comes online after reboot. Use `--no-service` to skip that.

Remove it with:

```bash
./runners/uninstall.sh --token AAAA
# or locally only:
./runners/uninstall.sh --local
```
