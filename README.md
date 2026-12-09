# MaCtrl Homebrew Tap

Single-formula Homebrew tap for the **MaCtrl** monorepo (`v0.2.0`).

## Architecture

MaCtrl follows a **single user-space rolling Python, zero-venv** design:

1. **Homebrew Bootstrapper (`Formula/mactrl.rb`)**:
   Depends only on Homebrew `uv` (no Homebrew `python@3.x` formula, no `libexec` virtualenv,
   and no pinned PyPI wheel resources). During `brew install`, it builds the native C
   `tcc-anchor` helper into `libexec/tcc-anchor`, stages minimal monorepo package sources
   (`packages/core`, `packages/host`, `packages/cli`) into `libexec/src`, and installs a
   self-healing POSIX `/bin/sh` launcher at `bin/mactrl`.
2. **Single Rolling `uv` Python (`~/.local/bin/python3`)**:
   On first run (or after a major Python version roll), `bin/mactrl` locates or installs the
   latest stable CPython via `uv`, links `~/.local/bin/python{,3}`, installs
   `mactrl-core[yaml-roundtrip]`, `mactrl-host`, and `mactrl` directly into that single
   interpreter with `uv pip install --break-system-packages` (zero venvs), and executes
   `python3 -I -B -m mpcli "$@"`.
3. **Exact Sync (`mactrl sync` / `mactrl sync-python`)**:
   User leaf packages, optional plugins (`containers`, `gateway`, `workspace`, `claude`,
   `canvas`, `colab`, `search-rag`, `vpnbox`, `tailscale-lanproxy`, `rime-rerank`,
   `macos-pdf-tools`), and MaCtrl's own `mactrl-core[yaml-roundtrip]`, `mactrl-host`, and
   `mactrl` packages are compiled and synced together inside the exact same single rolling
   `uv` Python, with console scripts linked into `~/.local/bin/`.

## Fresh-Mac Quickstart

```sh
brew tap niuyuanzhao/mactrl
brew install niuyuanzhao/mactrl/mactrl

# Initialize a starter declarative profile in your chosen config directory:
mactrl init --config ~/path/to/config

# Full idempotent workstation sync:
mactrl sync
```

## Formula

| Formula | Payload | Dependencies |
| --- | --- | --- |
| `mactrl` | Self-healing `bin/mactrl` launcher, staged `packages/{core,host,cli}` sources (`libexec/src`), and C `tcc-anchor` (`libexec/tcc-anchor`) | `uv` |

## Releasing & Stamping Checksums

1. Tag and push `v0.2.0` on `github.com/niuyuanzhao/mactrl`, then stamp the authoritative GitHub
   tag archive SHA-256 over HTTPS (never hash a local `git archive`):

   ```sh
   python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
   ```

2. Verify Ruby formula syntax locally:

   ```sh
   ruby -c Formula/mactrl.rb
   ```
