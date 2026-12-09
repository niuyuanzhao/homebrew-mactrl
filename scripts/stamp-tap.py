#!/usr/bin/env python3
"""Authoritative Homebrew tap release stamper for MaCtrl.

Downloads the published GitHub tag tarball over HTTPS (authoritative ``--fetch`` ONLY;
never hashes local archives), computes its SHA-256 digest, and updates ``homepage``,
``url``, and top-level ``sha256`` in ``Formula/mactrl.rb``.

Because ``Formula/mactrl.rb`` uses zero private virtualenvs and zero pinned Homebrew
PyPI wheel resources (bootstrapping directly into the single user-space rolling ``uv``
Python), only the single monorepo tag archive checksum is stamped here.

Example:
  python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
"""

from __future__ import annotations

import argparse
from collections.abc import Callable, Sequence
import hashlib
from pathlib import Path
import re
import sys
import urllib.request

_SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
_OWNER_RE = re.compile(r"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$")
_VERSION_RE = re.compile(r"^[0-9]+\.[0-9]+\.[0-9]+(?:[A-Za-z0-9._-]+)?$")

_OWNER_TOKEN = "<" + "OWNER>"
_HOME_PREFIX = "/" + "Users/"


def fetch_sha256(url: str) -> str:
    """Download an HTTPS release tarball and return its authoritative 64-hex SHA-256 digest."""
    if not url.startswith("https://"):
        raise ValueError(f"Release URL must use https://: {url!r}")
    if _OWNER_TOKEN in url or _HOME_PREFIX in url:
        raise ValueError(f"Release URL contains placeholder or local path: {url!r}")
    req = urllib.request.Request(url, headers={"User-Agent": "homebrew-mactrl-stamp-tap/3.0"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        if resp.status != 200:
            raise RuntimeError(f"HTTP {resp.status} fetching {url}")
        digest = hashlib.sha256()
        while chunk := resp.read(65536):
            digest.update(chunk)
        return digest.hexdigest()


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
    parser.add_argument("--owner", required=True, help="GitHub user or organization owning the `mactrl` monorepo.")
    parser.add_argument("--version", required=True, help="Release version (e.g. 0.2.0 or v0.2.0).")
    parser.add_argument(
        "--fetch",
        action="store_true",
        required=True,
        help="Fetch the authoritative GitHub tag tarball over HTTPS to compute its SHA-256 digest.",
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
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
