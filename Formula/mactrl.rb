class Mactrl < Formula
  desc "Declarative macOS workstation bootstrapper, CLI, and TCC-anchor lifecycle manager"
  homepage "https://github.com/niuyuanzhao/mactrl"
  # Release flow:
  #   1. Push v0.1.0 tags for `mactrl-core` and `mactrl`
  #   2. Run `python3 scripts/stamp-tap.py --owner <github-user> --version 0.1.0`
  #      (fetches authoritative GitHub tarball SHA-256 checksums by default)
  url "https://github.com/niuyuanzhao/mactrl/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "e35081a2231b85b22da76fd70f799fad980e179e450f01a25a05381938c9b94e"
  license "MIT"

  depends_on :macos
  # Pin Layer 1 to a concrete Homebrew minor Python so rolling `python@3` minor bumps
  # never break mactrl's libexec venv symlinks or compiled extensions.
  # Layer 2 (`~/.local/bin/python3`) stays 100% rolling via `uv` (`mactrl sync-python`).
  depends_on "python@3.13"
  depends_on "uv"

  resource "mactrl-core" do
    url "https://github.com/niuyuanzhao/mactrl-core/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "429b9c6104598e70e8aa90448eff06cbb2a42142abbcee80b7ed60df3d663550"
  end

  def install
    python = Formula["python@3.13"].opt_bin/"python3.13"
    system python, "-m", "venv", libexec

    core_stage = buildpath/"_mactrl-core"
    resource("mactrl-core").stage core_stage

    # Install bundled mactrl-core + mactrl into the isolated libexec venv.
    # Pass --find-links if an offline wheelhouse is staged in MACTRL_WHEELHOUSE.
    pip_args = ["install", "--no-cache-dir"]
    if (wheelhouse = ENV["MACTRL_WHEELHOUSE"]) && Dir.exist?(wheelhouse)
      pip_args += ["--no-index", "--find-links", wheelhouse]
    end
    system libexec/"bin/pip", *pip_args, core_stage
    system libexec/"bin/pip", *pip_args, "."

    (libexec/"tcc-anchor").mkpath
    system "make", "-C", "native/tcc-anchor", "BUILD_DIR=#{libexec/"tcc-anchor"}"

    pkgshare.install "examples" if (buildpath/"examples").exist?

    (bin/"mactrl").write <<~SH
      #!/bin/sh
      exec "#{opt_libexec}/bin/python" -I -B -m mpcli "$@"
    SH
    chmod 0755, bin/"mactrl"
  end

  test do
    help_output = shell_output("#{bin}/mactrl --help")
    assert_match "doctor", help_output
    assert_match "init", help_output
    assert_match "sync-python", help_output
    system opt_libexec/"bin/python", "-I", "-B", "-c", "import mpcore, mpcli, mphost"
    system opt_libexec/"tcc-anchor/tcc-anchor", "--once", "--pre", "/usr/bin/true", "--", "/usr/bin/true"
  end
end
