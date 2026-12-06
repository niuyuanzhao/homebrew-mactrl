# homebrew-mactrl

Ultra-lean single-formula Homebrew tap for the **MaCtrl** two-layer macOS workstation architecture.

## Two-Layer Architecture

1. **Layer 1 — Homebrew Bootstrapper (`Formula/mactrl.rb`)**:
   Installs only `mactrl` (`mpcli` + `mphost` + bundled `mactrl-core` + native C `tcc-anchor`),
   pulling Homebrew's rolling `python@3` and `uv`. Zero duplicate Python virtualenvs, zero pinned
   `python@3.14`, and zero bundled wheelhouses.
2. **Layer 2 — Single Rolling `uv` Python (`mactrl sync-python`)**:
   All 13 standalone MaCtrl Python tools (`mactrl-docker`, `uniclaudeproxy`, `claude-workspace`,
   `claude-code-kit`, `searxng-rag`, `vpnbox`, `tailscale-lanproxy`, `canvas-lms-mcp`,
   `colab-multi-mcp`, `rime-context-rerank`, `gemini-web-tui`, `macos-pdf-tools`, plus shared
   `mactrl-core`) are resolved together into one rolling `uv` Python (`~/.local/bin/python3`) using
   `uv pip compile --overrides python-overrides.txt` + `uv pip sync`, with console scripts symlinked
   into `~/.local/bin/`.

## Tap & Install

```bash
brew tap <OWNER>/mactrl
brew install mactrl

# Then reconcile your declarative profile and rolling uv Python tools:
mactrl doctor --profile /path/to/workstation.yaml
mactrl sync-python --profile /path/to/workstation.yaml
```

## Formula

| Formula | Description | Binaries & Native Helpers | Dependencies |
| --- | --- | --- | --- |
| `mactrl` | Declarative macOS workstation CLI (`mpcli`, `mphost`) + C `tcc-anchor` | `mactrl`, `libexec/tcc-anchor/tcc-anchor` | `python@3`, `uv` |

## Releasing & Stamping Checksums

Before publishing a tagged release on GitHub, stamp your GitHub owner, version, and SHA-256
checksums for both `mactrl` and `resource "mactrl-core"` inside `Formula/mactrl.rb`:

```bash
# Compute checksums from local tagged git repositories:
python3 scripts/stamp-tap.py --owner <github-user> --version 0.1.0 --repos-root ..

# Or compute authoritative checksums directly from published GitHub tag tarballs:
python3 scripts/stamp-tap.py --owner <github-user> --version 0.1.0 --fetch
```

## License

MIT — see [LICENSE](LICENSE).
