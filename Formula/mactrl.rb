class Mactrl < Formula
  desc "Declarative macOS workstation bootstrapper, CLI, and TCC-anchor lifecycle manager"
  homepage "https://github.com/niuyuanzhao/mactrl"
  # Release flow:
  #   1. Tag and push `v0.2.0` on the single `mactrl` monorepo.
  #   2. Stamp the authoritative GitHub tag archive SHA-256 over HTTPS:
  #        python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
  url "https://github.com/niuyuanzhao/mactrl/archive/refs/tags/v0.2.69.tar.gz"
  sha256 "6e5430c403fd45585e0a7c2b0690685e94354e906d0697362a908d15e572099b"
  license "MIT"

  depends_on :macos
  depends_on arch: :arm64
  # Zero private Homebrew Python or libexec virtualenv: mactrl bootstraps and runs
  # directly inside the single user-space rolling uv-managed CPython (`~/.local/bin/python3`).
  depends_on "go" => :build
  depends_on "uv"

  def install
    (libexec/"tcc-anchor").mkpath
    system "make", "-C", "native/tcc-anchor", "BUILD_DIR=#{libexec/"tcc-anchor"}"

    system "make", "-C", "native/claude-select", "BUILD_DIR=#{bin}"

    %w[core host cli].each do |pkg|
      dest = libexec/"src/packages/#{pkg}"
      dest.mkpath
      cp buildpath/"packages/#{pkg}/pyproject.toml", dest
      cp buildpath/"packages/#{pkg}/setup.py", dest if (buildpath/"packages/#{pkg}/setup.py").exist?
      cp_r buildpath/"packages/#{pkg}/src", dest
    end

    pkgshare.install "examples" if (buildpath/"examples").exist?

    launcher = <<~SH + <<~'SH'
      #!/bin/sh
      set -eu

      OPT_LIBEXEC="#{opt_libexec}"
      UV_BIN="${MACTRL_UV_BIN:-#{Formula["uv"].opt_bin}/uv}"
    SH
      LOCAL_BIN="${MACTRL_LOCAL_BIN:-${HOME}/.local/bin}"
      PY="${LOCAL_BIN}/python3"
      SRC_ROOT="${MACTRL_HOMEBREW_SRC:-${OPT_LIBEXEC}/src}"

      export MACTRL_TCC_ANCHOR_BIN="${MACTRL_TCC_ANCHOR_BIN:-${OPT_LIBEXEC}/tcc-anchor/tcc-anchor}"
      export MACTRL_HOMEBREW_SRC="${SRC_ROOT}"

      _mactrl_ready() {
        [ -x "${PY}" ] && "${PY}" -I -B -c "import mpcli, mpcore, mphost, ruamel.yaml" >/dev/null 2>&1
      }

      if ! _mactrl_ready; then
        if [ ! -x "${UV_BIN}" ]; then
          UV_BIN="$(command -v uv 2>/dev/null || true)"
        fi
        if [ -z "${UV_BIN}" ] || [ ! -x "${UV_BIN}" ]; then
          printf '%s\n' "mactrl: uv executable not found; install with 'brew install uv'." >&2
          exit 1
        fi

        if [ -x "${PY}" ] && "${PY}" -I -B -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 12) else 1)" >/dev/null 2>&1; then
          TARGET_PY="${PY}"
          LINK_NEEDED=0
        else
          TARGET_PY="$(/usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python find --no-config --no-project --managed-python --no-python-downloads --resolve-links '>=3.12' 2>/dev/null || true)"
          if [ -z "${TARGET_PY}" ] || [ ! -x "${TARGET_PY}" ]; then
            LATEST_PY="$(/usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python list --no-config --only-downloads --managed-python 2>/dev/null \
              | awk '$1 ~ /^cpython-[0-9]+\.[0-9]+\.[0-9]+-/ && $1 !~ /\+/ { sub(/^cpython-/, "", $1); sub(/-.*/, "", $1); print $1; exit }')"
            if [ -n "${LATEST_PY}" ]; then
              /usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python install --no-config --no-bin "${LATEST_PY}" >&2
              TARGET_PY="$(/usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python find --no-config --no-project --managed-python --no-python-downloads --resolve-links "${LATEST_PY}")"
            else
              /usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python install --no-config --no-bin --directory / >&2
              TARGET_PY="$(/usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" python find --no-config --no-project --managed-python --no-python-downloads --resolve-links '>=3.12')"
            fi
          fi
          LINK_NEEDED=1
        fi

        STAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/mactrl-bootstrap.XXXXXX")"
        trap 'rm -rf "${STAGE_DIR}"' EXIT HUP INT TERM
        cp -R "${SRC_ROOT}/packages" "${STAGE_DIR}/packages"
        chmod -R u+w "${STAGE_DIR}/packages"

        if [ "${MACTRL_OFFLINE:-0}" = "1" ]; then
          /usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" pip install --no-config --offline --python "${TARGET_PY}" --break-system-packages \
            "${STAGE_DIR}/packages/core[yaml-roundtrip]" \
            "${STAGE_DIR}/packages/host" \
            "${STAGE_DIR}/packages/cli" >&2
        else
          /usr/bin/env -u UV_PYTHON -u VIRTUAL_ENV "${UV_BIN}" pip install --no-config --python "${TARGET_PY}" --break-system-packages \
            "${STAGE_DIR}/packages/core[yaml-roundtrip]" \
            "${STAGE_DIR}/packages/host" \
            "${STAGE_DIR}/packages/cli" >&2
        fi
        rm -rf "${STAGE_DIR}"
        trap - EXIT HUP INT TERM

        if [ "${LINK_NEEDED}" = "1" ]; then
          mkdir -p "${LOCAL_BIN}"
          ln -sfh "${TARGET_PY}" "${LOCAL_BIN}/python"
          ln -sfh "${TARGET_PY}" "${LOCAL_BIN}/python3"
        fi
      fi

      exec "${PY}" -I -B -m mpcli "$@"
    SH
    (bin/"mactrl").write launcher
    chmod 0755, bin/"mactrl"
  end

  test do
    assert_predicate bin/"mactrl", :executable?
    system "/bin/sh", "-n", bin/"mactrl"
    %w[core host cli].each do |pkg|
      assert_predicate opt_libexec/"src/packages/#{pkg}/pyproject.toml", :exist?
      assert_predicate opt_libexec/"src/packages/#{pkg}/src", :directory?
    end
    system opt_libexec/"tcc-anchor/tcc-anchor", "--once", "--pre", "/usr/bin/true", "--", "/usr/bin/true"
    assert_predicate bin/"claude-select", :executable?
    assert_match "claude-select", shell_output("#{bin/"claude-select"} --version")
  end
end
