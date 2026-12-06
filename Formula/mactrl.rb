class Mactrl < Formula
  desc "Declarative macOS workstation bootstrapper, CLI, and TCC-anchor lifecycle manager"
  homepage "https://github.com/OWNER/mactrl"
  # Replace OWNER and sha256 via `scripts/stamp-tap.py --owner <github-user> --version 0.1.0`
  url "https://github.com/OWNER/mactrl/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  license "MIT"

  depends_on :macos
  depends_on "python@3"
  depends_on "uv"

  resource "mactrl-core" do
    url "https://github.com/OWNER/mactrl-core/archive/refs/tags/v0.1.0.tar.gz"
    sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  end

  def install
    python = Formula["python@3"].opt_bin/"python3"
    system python, "-m", "venv", libexec

    core_stage = buildpath/"_mactrl-core"
    resource("mactrl-core").stage core_stage

    system libexec/"bin/pip", "install", "--no-cache-dir", core_stage
    system libexec/"bin/pip", "install", "--no-cache-dir", "."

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
    assert_match "sync-python", help_output
    system opt_libexec/"bin/python", "-I", "-B", "-c", "import mpcore, mpcli, mphost"
    system opt_libexec/"tcc-anchor/tcc-anchor", "--once", "--pre", "/usr/bin/true", "--", "/usr/bin/true"
  end
end
