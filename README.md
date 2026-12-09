# MaCtrl Homebrew Tap

Single-formula Homebrew tap for the **MaCtrl** monorepo (`v0.2.0`).

## Architecture

1. **Layer 1 — Homebrew Bootstrapper (`Formula/mactrl.rb`)**:
   Installs `mactrl` (`packages/core[yaml-roundtrip]`, `packages/host`, `packages/cli`, and the
   native C `tcc-anchor` helper) from the single `mactrl` monorepo tag archive into an isolated
   `libexec` virtualenv pinned to Homebrew `python@3.13` + `uv`. Every Layer-1 PyPI runtime
   dependency (including `ruamel.yaml` for comment-preserving YAML round-tripping and `setuptools`)
   is pinned as a checksum-verified Homebrew `resource` stanza and installed strictly offline via
   `--no-index --find-links`.
2. **Layer 2 — Rolling `uv` Python (`mactrl sync`)**:
   Optional plugins (`containers`, `gateway`, `workspace`, `claude`, `canvas`, `colab`,
   `search-rag`, `vpnbox`, `tailscale-lanproxy`, `rime-rerank`, `macos-pdf-tools`)
   install from one version-matched checkout of the `mactrl` monorepo (`{source_dir}/packages/...`)
   into `~/.local/bin/python3` via `uv`, with console scripts mapped into `~/.local/bin/`.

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
| `mactrl` | `mactrl-core[yaml-roundtrip]`, `mactrl-host`, `mactrl` CLI (`bin/mactrl`), and C `tcc-anchor` | `python@3.13`, `uv` |

## Releasing & Stamping Checksums

1. Refresh the Layer-1 lockfile and pinned PyPI `resource` stanzas in `Formula/mactrl.rb`:

   ```sh
   python3 scripts/stamp-tap.py --refresh-resources ../platform/packages/cli/requirements.lock
   ```

2. Tag and push `v0.2.0` on `github.com/niuyuanzhao/mactrl`, then stamp the authoritative GitHub
   tag archive SHA-256 over HTTPS (never hash a local `git archive`):

   ```sh
   python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
   ```

3. Verify Ruby formula syntax locally:

   ```sh
   ruby -c Formula/mactrl.rb
   ```
