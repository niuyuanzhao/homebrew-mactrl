#!/usr/bin/env python3
"""Authoritative Homebrew tap release stamper and PyPI resource generator for MaCtrl.

Supports two operations:
  1. Release tarball stamping (authoritative HTTPS ``--fetch`` ONLY; never hashes local archives):
     Downloads the published GitHub tag tarball over HTTPS, computes its SHA-256 digest, and
     updates ``homepage``, ``url``, and top-level ``sha256`` in ``Formula/mactrl.rb``.
  2. Pinned PyPI resource refresh (``--refresh-resources <pylock.toml>``):
     Parses a PEP 751 ``pylock.toml`` (such as ``platform/packages/cli/requirements.lock``) and
     regenerates the pinned ``resource "<pkg>"`` stanzas inside ``Formula/mactrl.rb`` between
     ``# >>> PYPI_RESOURCES >>>`` and ``# <<< PYPI_RESOURCES <<<`` markers.

Examples:
  python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
  python3 scripts/stamp-tap.py --refresh-resources ../platform/packages/cli/requirements.lock
"""

from __future__ import annotations

import argparse
from collections.abc import Callable, Sequence
import hashlib
from pathlib import Path
import re
import sys
import tomllib
from typing import Any
import urllib.request

_SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
_OWNER_RE = re.compile(r"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$")
_VERSION_RE = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+(?:[A-Za-z0-9._-]+)?$")
_RESOURCES_START = "  # >>> PYPI_RESOURCES >>>"
_RESOURCES_END = "  # <<< PYPI_RESOURCES <<<"


_OWNER_TOKEN = "<" + "OWNER>"
_HOME_PREFIX = "/" + "Users/"


def fetch_sha256(url: str) -> str:
    """Download an HTTPS release tarball and return its authoritative 64-hex SHA-256 digest."""
    if not url.startswith("https://"):
        raise ValueError(f"Release URL must use https://: {url!r}")
    if _OWNER_TOKEN in url or _HOME_PREFIX in url:
        raise ValueError(f"Release URL contains placeholder or local path: {url!r}")
    req = urllib.request.Request(url, headers={"User-Agent": "homebrew-mactrl-stamp-tap/2.0"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        if resp.status != 200:
            raise RuntimeError(f"HTTP {resp.status} fetching {url}")
        digest = hashlib.sha256()
        while chunk := resp.read(65536):
            digest.update(chunk)
        return digest.hexdigest()


def _select_package_artifacts(pkg: dict[str, Any]) -> tuple[dict[str, Any] | None, dict[str, Any] | None]:
    """Return ``(universal_or_arm_artifact, intel_fallback_artifact)`` from a pylock.toml package entry.

    Pure-Python (``none-any.whl``) and macOS ``universal2`` wheels return ``(artifact, None)`` so a
    single top-level ``resource`` stanza serves both Apple Silicon and Intel Macs. Arch-specific
    wheels return ``(arm64_wheel, intel_wheel_or_sdist)`` for ``on_arm`` / ``on_intel`` blocks.
    """
    wheels = [w for w in (pkg.get("wheels") or []) if isinstance(w, dict)]
    sdist = pkg.get("sdist") if isinstance(pkg.get("sdist"), dict) else None

    for wheel in wheels:
        url = str(wheel.get("url") or "")
        if "none-any.whl" in url or ("macosx" in url and "universal2" in url):
            return wheel, None

    arm_wheel = next(
        (w for w in wheels if "macosx" in str(w.get("url") or "") and "arm64" in str(w.get("url") or "")),
        None,
    )
    intel_wheel = next(
        (w for w in wheels if "macosx" in str(w.get("url") or "") and "x86_64" in str(w.get("url") or "")),
        None,
    )
    if arm_wheel is not None:
        return arm_wheel, intel_wheel
    if sdist is not None:
        return sdist, None
    raise ValueError(f"Package {pkg.get('name')!r} has neither a compatible wheel nor sdist in lockfile.")


def _validate_artifact(pkg_name: str, artifact: dict[str, Any]) -> tuple[str, str]:
    url = str(artifact.get("url") or "").strip()
    hashes = artifact.get("hashes") or {}
    sha256 = str(hashes.get("sha256") or "").strip().lower()
    if not url.startswith("https://files.pythonhosted.org/"):
        raise ValueError(f"Unexpected PyPI artifact URL for {pkg_name!r}: {url!r}")
    if not _SHA256_RE.fullmatch(sha256):
        raise ValueError(f"Invalid SHA-256 for {pkg_name!r}: {sha256!r}")
    return url, sha256


def render_pypi_resources(lockfile_path: Path) -> str:
    """Render pinned Homebrew ``resource`` blocks from a PEP 751 ``pylock.toml`` lockfile."""
    data = tomllib.loads(lockfile_path.read_text(encoding="utf-8"))
    packages = data.get("packages")
    if not isinstance(packages, list) or not packages:
        raise ValueError(f"No [[packages]] entries found in {lockfile_path}")

    universal_blocks: list[str] = []
    arm_blocks: list[str] = []
    intel_blocks: list[str] = []

    for pkg in sorted(packages, key=lambda item: str(item.get("name") or "").lower()):
        name = str(pkg.get("name") or "").strip()
        if not name:
            raise ValueError("Encountered package without a name in lockfile.")
        primary, intel_alt = _select_package_artifacts(pkg)
        assert primary is not None
        p_url, p_sha = _validate_artifact(name, primary)
        is_arm_specific = "macosx" in p_url and "arm64" in p_url
        if not is_arm_specific and intel_alt is None:
            universal_blocks.append(
                f'  resource "{name}" do\n'
                f'    url "{p_url}"\n'
                f'    sha256 "{p_sha}"\n'
                f"  end"
            )
        else:
            arm_blocks.append(
                f'    resource "{name}" do\n'
                f'      url "{p_url}"\n'
                f'      sha256 "{p_sha}"\n'
                f"    end"
            )
            if intel_alt is not None:
                i_url, i_sha = _validate_artifact(name, intel_alt)
                intel_blocks.append(
                    f'    resource "{name}" do\n'
                    f'      url "{i_url}"\n'
                    f'      sha256 "{i_sha}"\n'
                    f"    end"
                )

    sections: list[str] = []
    if universal_blocks:
        sections.append("\n\n".join(universal_blocks))
    if arm_blocks:
        sections.append("  on_arm do\n" + "\n\n".join(arm_blocks) + "\n  end")
    if intel_blocks:
        sections.append("  on_intel do\n" + "\n\n".join(intel_blocks) + "\n  end")
    return "\n\n".join(sections)


def refresh_formula_resources(formula_path: Path, lockfile_path: Path, *, dry_run: bool = False) -> bool:
    """Replace the pinned PyPI resource block in ``Formula/mactrl.rb`` from ``lockfile_path``."""
    original = formula_path.read_text(encoding="utf-8")
    start_idx = original.find(_RESOURCES_START)
    end_idx = original.find(_RESOURCES_END)
    if start_idx == -1 or end_idx == -1 or end_idx <= start_idx:
        raise ValueError(f"Formula {formula_path} is missing PYPI_RESOURCES markers.")
    rendered = render_pypi_resources(lockfile_path)
    replacement = f"{_RESOURCES_START}\n{rendered}\n{_RESOURCES_END}"
    updated = original[:start_idx] + replacement + original[end_idx + len(_RESOURCES_END):]
    if updated != original and not dry_run:
        formula_path.write_text(updated, encoding="utf-8")
    return updated != original


def stamp_mactrl_formula(
    formula_path: Path,
    *,
    owner: str,
    version: str,
    sha256: str,
    dry_run: bool = False,
) -> bool:
    """Stamp ``homepage``, ``url``, and top-level ``sha256`` for single-monorepo ``Formula/mactrl.rb``."""
    if not _OWNER_RE.fullmatch(owner):
        raise ValueError(f"Invalid GitHub owner {owner!r}.")
    clean_version = version.lstrip("v")
    if not _VERSION_RE.fullmatch(clean_version):
        raise ValueError(f"Invalid release version {version!r}.")
    if not _SHA256_RE.fullmatch(sha256):
        raise ValueError(f"Invalid SHA-256 digest {sha256!r} (expected 64 lowercase hex chars).")

    tag = f"v{clean_version}"
    original = formula_path.read_text(encoding="utf-8")
    updated = re.sub(
        r'homepage "https://github\.com/[^/]+/mactrl"',
        f'homepage "https://github.com/{owner}/mactrl"',
        original,
        count=1,
    )
    updated, count = re.subn(
        r'(  url ")https://github\.com/[^/]+/mactrl/archive/refs/tags/[^"]+\.tar\.gz("\n  sha256 ")[^"]+(")',
        rf'\g<1>https://github.com/{owner}/mactrl/archive/refs/tags/{tag}.tar.gz\g<2>{sha256}\g<3>',
        updated,
        count=1,
    )
    if count != 1:
        raise ValueError(f"Could not locate top-level url/sha256 block in {formula_path}.")
    if _OWNER_TOKEN in updated:
        raise ValueError(f"Unreplaced owner placeholder remains in {formula_path}.")
    if updated != original and not dry_run:
        formula_path.write_text(updated, encoding="utf-8")
    return updated != original


def main(
    argv: Sequence[str] | None = None,
    *,
    fetcher: Callable[[str], str] = fetch_sha256,
) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--owner", help="GitHub user or organization owning the `mactrl` monorepo.")
    parser.add_argument("--version", help="Release version (e.g. 0.2.0 or v0.2.0).")
    parser.add_argument(
        "--fetch",
        action="store_true",
        help="Fetch the authoritative GitHub tag tarball over HTTPS to compute its SHA-256 digest.",
    )
    parser.add_argument(
        "--refresh-resources",
        type=Path,
        default=None,
        help="Regenerate pinned PyPI resource stanzas from a PEP 751 pylock.toml lockfile.",
    )
    parser.add_argument(
        "--formula",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "Formula" / "mactrl.rb",
        help="Path to Formula/mactrl.rb.",
    )
    parser.add_argument("--dry-run", action="store_true", help="Validate and print plan without writing files.")
    args = parser.parse_args(argv)

    formula_path = args.formula.resolve()
    if not formula_path.is_file():
        print(f"ERROR: Formula not found: {formula_path}", file=sys.stderr)
        return 2

    did_work = False
    if args.refresh_resources is not None:
        lockfile = args.refresh_resources.resolve()
        if not lockfile.is_file():
            print(f"ERROR: Lockfile not found: {lockfile}", file=sys.stderr)
            return 2
        changed = refresh_formula_resources(formula_path, lockfile, dry_run=args.dry_run)
        mode = "dry-run" if args.dry_run else ("updated" if changed else "unchanged")
        print(f"[{mode}] refreshed PyPI resources in {formula_path} from {lockfile}")
        did_work = True

    if args.owner or args.version or args.fetch:
        if not args.owner or not args.version:
            print("ERROR: --owner and --version are required for release stamping.", file=sys.stderr)
            return 2
        clean_version = args.version.lstrip("v")
        url = f"https://github.com/{args.owner}/mactrl/archive/refs/tags/v{clean_version}.tar.gz"
        digest = fetcher(url)
        changed = stamp_mactrl_formula(
            formula_path,
            owner=args.owner,
            version=clean_version,
            sha256=digest,
            dry_run=args.dry_run,
        )
        mode = "dry-run" if args.dry_run else ("updated" if changed else "unchanged")
        print(f"[{mode}] {formula_path} (owner={args.owner}, tag=v{clean_version}, sha256={digest})")
        did_work = True

    if not did_work:
        parser.print_help(sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
