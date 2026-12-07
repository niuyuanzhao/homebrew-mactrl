# homebrew-mactrl

Ultra-lean single-formula Homebrew tap for the **MaCtrl** two-layer macOS workstation architecture.

## Two-Layer Architecture

1. **Layer 1 — Homebrew Bootstrapper (`Formula/mactrl.rb`)**:
   Installs only `mactrl` (`mpcli` + `mphost` + bundled `mactrl-core` + native C `tcc-anchor`),
   pinned to Homebrew `python@3.13` + `uv` so rolling Homebrew `python@3` minor bumps never break
   `mactrl`'s isolated `libexec` virtualenv. Zero duplicate tool virtualenvs and zero bundled
   wheelhouses.
2. **Layer 2 — Single Rolling `uv` Python (`mactrl sync`)**:
   All 13 standalone MaCtrl Python tools (`mactrl-docker`, `uniclaudeproxy`, `claude-workspace`,
   `claude-code-kit`, `searxng-rag`, `vpnbox`, `tailscale-lanproxy`, `canvas-lms-mcp`,
   `colab-multi-mcp`, `rime-context-rerank`, `gemini-web-tui`, `macos-pdf-tools`, plus shared
   `mactrl-core`) are declared via single-source `plugins:` (`source: github:<OWNER>/<repo>@main`
   or `path:<dir>`) and resolved together into one rolling `uv` Python (`~/.local/bin/python3`)
   using `uv pip compile --overrides` + `uv pip sync`, with console scripts symlinked into
   `~/.local/bin/`.

## Fresh-Mac Quickstart

```bash
brew tap niuyuanzhao/mactrl
brew install mactrl

# Initialize a starter declarative profile (or point to your existing private config repo):
mactrl init
mactrl plugin add github:niuyuanzhao/mactrl-docker@main

# Full idempotent workstation sync (fetches plugins, Brew leaves, rolling uv Python, shell, services):
mactrl sync
```

## Formula

| Formula | Description | Binaries & Native Helpers | Dependencies |
| --- | --- | --- | --- |
| `mactrl` | Declarative macOS workstation CLI (`mpcli`, `mphost`) + C `tcc-anchor` | `mactrl`, `libexec/tcc-anchor/tcc-anchor` | `python@3.13`, `uv` |

## Releasing & Stamping Checksums

Before publishing a tagged release on GitHub, stamp your GitHub owner, version, and SHA-256
checksums for both `mactrl` and `resource "mactrl-core"` inside `Formula/mactrl.rb`:

```bash
# Default: compute authoritative checksums directly from published GitHub tag tarballs:
python3 scripts/stamp-tap.py --owner <github-user> --version 0.1.0

# Or compute checksums from local tagged git repositories:
python3 scripts/stamp-tap.py --owner <github-user> --version 0.1.0 --repos-root ..
```

## License

MIT — see [LICENSE](LICENSE).
