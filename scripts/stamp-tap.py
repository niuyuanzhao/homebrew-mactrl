#!/usr/bin/env python3
"""Stamp GitHub owner, release tag, and SHA-256 checksums in Formula/mactrl.rb.

Updates both the top-level `mactrl` formula source URL/sha256 and the nested
`resource "mactrl-core"` URL/sha256.

Supports two checksum sources:
  1. Local git archives (`--repos-root /path/to/mactrl-repos`) via `git archive v<version>`
  2. Remote GitHub release tarballs (`--fetch`) downloaded over HTTPS

Example:
  python3 scripts/stamp-tap.py --owner myuser --version 0.1.0 --repos-root ..
  python3 scripts/stamp-tap.py --owner myuser --version 0.1.0 --fetch
"""

from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import sys
import urllib.request


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _sha256_from_git_archive(repo_dir: Path, repo_name: str, tag: str, version: str) -> str:
    if not (repo_dir / ".git").exists():
        raise FileNotFoundError(f"Not a git repository: {repo_dir}")
    proc = subprocess.run(
        [
            "git",
            "-C",
            str(repo_dir),
            "archive",
            "--format=tar.gz",
            f"--prefix={repo_name}-{version}/",
            tag,
        ],
        capture_output=True,
        check=True,
    )
    return _sha256_bytes(proc.stdout)


def _sha256_from_url(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "homebrew-mactrl-stamp-tap/1.0"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        if resp.status != 200:
            raise RuntimeError(f"HTTP {resp.status} fetching {url}")
        h = hashlib.sha256()
        while chunk := resp.read(65536):
            h.update(chunk)
        return h.hexdigest()


def _stamp_mactrl_formula(
    path: Path,
    *,
    owner: str,
    tag: str,
    core_tag: str,
    mactrl_sha256: str,
    core_sha256: str,
) -> bool:
    original = path.read_text(encoding="utf-8")

    updated = re.sub(
        r'homepage "https://github\.com/[^/]+/mactrl"',
        f'homepage "https://github.com/{owner}/mactrl"',
        original,
        count=1,
    )

    # Top-level mactrl url + sha256
    updated = re.sub(
        r'(  url ")https://github\.com/[^/]+/mactrl/archive/refs/tags/[^"]+\.tar\.gz("\n  sha256 ")[0-9a-f]{64}(")',
        rf'\g<1>https://github.com/{owner}/mactrl/archive/refs/tags/{tag}.tar.gz\g<2>{mactrl_sha256}\g<3>',
        updated,
        count=1,
    )

    # Nested resource "mactrl-core" url + sha256
    updated = re.sub(
        r'(  resource "mactrl-core" do\n    url ")https://github\.com/[^/]+/mactrl-core/archive/refs/tags/[^"]+\.tar\.gz("\n    sha256 ")[0-9a-f]{64}(")',
        rf'\g<1>https://github.com/{owner}/mactrl-core/archive/refs/tags/{core_tag}.tar.gz\g<2>{core_sha256}\g<3>',
        updated,
        count=1,
    )

    if updated != original:
        path.write_text(updated, encoding="utf-8")
        return True
    return False


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--owner", required=True, help="GitHub user or organization owning the repositories.")
    parser.add_argument("--version", default="0.1.0", help="Release version for mactrl (with or without leading 'v').")
    parser.add_argument("--core-version", default=None, help="Release version for mactrl-core (defaults to --version).")
    source = parser.add_mutually_exclusive_group(required=False)
    source.add_argument(
        "--repos-root",
        type=Path,
        help="Directory containing local checkouts of `mactrl` and `mactrl-core` (computes SHA-256 via git archive).",
    )
    source.add_argument(
        "--fetch",
        action="store_true",
        help="Fetch published GitHub tag tarballs over HTTPS to compute authoritative GitHub SHA-256 digests (default).",
    )
    parser.add_argument(
        "--formula",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "Formula" / "mactrl.rb",
        help="Path to Formula/mactrl.rb.",
    )
    parser.add_argument("--dry-run", action="store_true", help="Compute hashes and print plan without writing files.")
    args = parser.parse_args(argv)

    version = args.version.lstrip("v")
    core_version = (args.core_version or args.version).lstrip("v")
    tag = f"v{version}"
    core_tag = f"v{core_version}"
    formula_path = args.formula.resolve()
    repos_root = args.repos_root.resolve() if args.repos_root else None

    if not formula_path.is_file():
        print(f"ERROR: Formula not found: {formula_path}", file=sys.stderr)
        return 2

    digests: dict[str, str] = {}
    for repo_name, rver, rtag in (("mactrl", version, tag), ("mactrl-core", core_version, core_tag)):
        url = f"https://github.com/{args.owner}/{repo_name}/archive/refs/tags/{rtag}.tar.gz"
        if repos_root is not None:
            digests[repo_name] = _sha256_from_git_archive(repos_root / repo_name, repo_name, rtag, rver)
        else:
            digests[repo_name] = _sha256_from_url(url)

    if args.dry_run:
        for name, digest in digests.items():
            print(f"[dry-run] {name:14s} sha256={digest}")
        return 0

    changed = _stamp_mactrl_formula(
        formula_path,
        owner=args.owner,
        tag=tag,
        core_tag=core_tag,
        mactrl_sha256=digests["mactrl"],
        core_sha256=digests["mactrl-core"],
    )
    status = "updated" if changed else "unchanged"
    print(f"[{status}] {formula_path} (owner={args.owner}, mactrl={tag}, mactrl-core={core_tag})")
    for name, digest in digests.items():
        print(f"  {name:14s} sha256={digest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
