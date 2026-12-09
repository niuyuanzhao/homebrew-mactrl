class Mactrl < Formula
  desc "Declarative macOS workstation bootstrapper, CLI, and TCC-anchor lifecycle manager"
  homepage "https://github.com/niuyuanzhao/mactrl"
  # Release flow:
  #   1. Tag and push `v0.2.0` on the single `mactrl` monorepo.
  #   2. Refresh pinned Layer-1 PyPI resources from `platform/packages/cli/requirements.lock`:
  #        python3 scripts/stamp-tap.py --refresh-resources ../platform/packages/cli/requirements.lock
  #   3. Stamp the authoritative GitHub tag archive SHA-256 over HTTPS:
  #        python3 scripts/stamp-tap.py --owner niuyuanzhao --version 0.2.0 --fetch
  url "https://github.com/niuyuanzhao/mactrl/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "0e0a793a90f76ceed8c4745f44d8573549a7c5195ac18deb98097598fafe1b62"
  license "MIT"

  depends_on :macos
  depends_on arch: :arm64
  # Pin Layer 1 to a concrete Homebrew minor Python so rolling `python@3` minor bumps
  # never break mactrl's libexec venv symlinks or compiled extensions.
  # Layer 2 (`~/.local/bin/python3`) stays rolling via `uv` (`mactrl sync-python`).
  depends_on "python@3.13"
  depends_on "uv"

  # >>> PYPI_RESOURCES >>>
  resource "annotated-doc" do
    url "https://files.pythonhosted.org/packages/5e/b1/9530d6bee606979d54501adcc767d958a38929827f11a524b0d93429d2ad/annotated_doc-0.0.7-py3-none-any.whl"
    sha256 "6bc31bbbec6dfaaedc1676dbc11dbda96fe22a2b5c400e9ebad113fec44a9dc6"
  end

  resource "annotated-types" do
    url "https://files.pythonhosted.org/packages/99/91/8acff4f5e50511b911bbccb72b8628a49c68ce14148cd9f6431094859a90/annotated_types-0.8.0-py3-none-any.whl"
    sha256 "f072f4d804ea359e4eaf198b1af7a8b0943881a87f31bb764f8bf219bb9419e0"
  end

  resource "anyio" do
    url "https://files.pythonhosted.org/packages/a9/16/7757fb84c819accc7d7e9af5291b261e4abb8627ee040f99e7d35ef2457a/anyio-4.16.0-py3-none-any.whl"
    sha256 "c66ae634e0b8228396b801741beb3294326d4b6102f7bba4041c0dfb58c29026"
  end

  resource "certifi" do
    url "https://files.pythonhosted.org/packages/6d/39/5eec3296860b94ac20bb8ed807725b88f6adfab3f343df592afd975f5f86/certifi-2026.11.20-py3-none-any.whl"
    sha256 "7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f"
  end

  resource "h11" do
    url "https://files.pythonhosted.org/packages/04/4b/29cac41a4d98d144bf5f6d33995617b185d14b22401f75ca86f384e87ff1/h11-0.16.0-py3-none-any.whl"
    sha256 "63cf8bbe7522de3bf65932fda1d9c2772064ffb3dae62d55932da54b31cb6c86"
  end

  resource "httpcore" do
    url "https://files.pythonhosted.org/packages/7e/f5/f66802a942d491edb555dd61e3a9961140fd64c90bce1eafd741609d334d/httpcore-1.0.9-py3-none-any.whl"
    sha256 "2d400746a40668fc9dec9810239072b40b4484b640a8c38fd654a024c7a1bf55"
  end

  resource "httpx" do
    url "https://files.pythonhosted.org/packages/82/c6/dddba524648da23345e446e6413530474e19e44122dba752d34ae7c4ae57/httpx-0.29.0-py3-none-any.whl"
    sha256 "6734dcf742ced6e8018e45d3f9f7728975b6b3e1085a24f3e2c056069d858bd1"
  end

  resource "idna" do
    url "https://files.pythonhosted.org/packages/1a/b2/3b613e8a32f9de30d202ae40031f4946248eb716797a3ecb4fc9d9610ef5/idna-3.21-py3-none-any.whl"
    sha256 "387ab0bbea1ee7a196ea5b24eb007bad0242cc3127fe96713939942bc9e720d7"
  end

  resource "lxml" do
    url "https://files.pythonhosted.org/packages/f0/33/04f722cbf7151ed8867ac11617b3b88b2cd29d47dc1951c0b87f64233fde/lxml-6.2.1-cp313-cp313-macosx_10_13_universal2.whl"
    sha256 "759d057e3e59f5aace82069c7855016f5a0cb86e2fef517db1e64492efcd4bed"
  end

  resource "markdown-it-py" do
    url "https://files.pythonhosted.org/packages/c9/31/5f0ac2f1a1c67423c995c731a11cd4ad05d081a2be969d74f868bdb9cc70/markdown_it_py-4.3.0-py3-none-any.whl"
    sha256 "7aa1511a46c39138de78d9eba92ce47e63124d8003fc98b3a351909e04239efa"
  end

  resource "mdurl" do
    url "https://files.pythonhosted.org/packages/b3/38/89ba8ad64ae25be8de66a6d463314cf1eb366222074cfda9ee839c56a4b4/mdurl-0.1.2-py3-none-any.whl"
    sha256 "84008a41e51615a49fc9966191ff91509e3c40b939176e643fd50a5c2196b8f8"
  end

  resource "packaging" do
    url "https://files.pythonhosted.org/packages/ba/7b/5504f91c9c2733f693d7759e50ede5d27119d4da7e5836c46d3b5ff81d56/packaging-26.4-py3-none-any.whl"
    sha256 "81383611a09c1bc0b08b76e0fd5829d7c6824c65b27a6aee339da133f4233ea2"
  end

  resource "pydantic" do
    url "https://files.pythonhosted.org/packages/8a/8c/824a686c4ba815ddb0722f9e66272088bccd4e1ae1d2f7015375e4a4fc7f/pydantic-2.14.4-py3-none-any.whl"
    sha256 "653a2ad9f6d8858529c77c72717d0ea991d6c6837fe683246b2f4b2bbfc3fadc"
  end

  resource "pygments" do
    url "https://files.pythonhosted.org/packages/71/46/17f022dd3e953bf20a04a028a21ec746d942f8d2af30fa0f124fa0e6a684/pygments-2.21.0-py3-none-any.whl"
    sha256 "2363c69b61c4a97c838da3b130dcd6468f4848992b21a82f2a63ec34377137d9"
  end

  resource "python-dotenv" do
    url "https://files.pythonhosted.org/packages/60/d1/38f3a3405989a89ac18390803e70c6ad7c7760da4f9b83cbeca0c44a0c72/python_dotenv-1.2.4-py3-none-any.whl"
    sha256 "42269a8a5b3fd54ffa6f3d84b18abed50064717576b4ecf03dc4a55d8aa04fdc"
  end

  resource "rich" do
    url "https://files.pythonhosted.org/packages/82/3b/64d4899d73f91ba49a8c18a8ff3f0ea8f1c1d75481760df8c68ef5235bf5/rich-15.0.0-py3-none-any.whl"
    sha256 "33bd4ef74232fb73fe9279a257718407f169c09b78a87ad3d296f548e27de0bb"
  end

  resource "ruamel-yaml" do
    url "https://files.pythonhosted.org/packages/b8/0c/51f6841f1d84f404f92463fc2b1ba0da357ca1e3db6b7fbda26956c3b82a/ruamel_yaml-0.19.1-py3-none-any.whl"
    sha256 "27592957fedf6e0b62f281e96effd28043345e0e66001f97683aa9a40c667c93"
  end

  resource "setuptools" do
    url "https://files.pythonhosted.org/packages/ef/55/6dc6d6bb953bdfc52519a0059592c52b6e3b8ad51cf8256dffceb55b0610/setuptools-84.2.1-py3-none-any.whl"
    sha256 "ca140b45d5325a9478f880e351484f62fef15f336462e449ca0c03c873d589c2"
  end

  resource "shellingham" do
    url "https://files.pythonhosted.org/packages/e0/f9/0595336914c5619e5f28a1fb793285925a8cd4b432c9da0a987836c7f822/shellingham-1.5.4-py2.py3-none-any.whl"
    sha256 "7ecfff8f2fd72616f7481040475a65b2bf8af90a56c89140852d1120324e8686"
  end

  resource "tomlkit" do
    url "https://files.pythonhosted.org/packages/c3/49/6b0a22e69c844c0b18cb66c206bdd791693d0cf845badc5f84e6448f2192/tomlkit-0.15.3-py3-none-any.whl"
    sha256 "a83ce6de3b648e68dd9b50aabadad749ba823eb58b1d026f3c0a283c4767a9c1"
  end

  resource "typer" do
    url "https://files.pythonhosted.org/packages/d9/43/a3e7ce867dc4fa852f4223ada99d29bc9ba5faf32496b63ec587cd10a0d7/typer-0.29.3-py3-none-any.whl"
    sha256 "1fd37275046faecc86caa2e0e313978c10db71533fc0fe1a48f4e03a60efc23c"
  end

  resource "typing-extensions" do
    url "https://files.pythonhosted.org/packages/49/d3/b8441a820a491ddfc024b0b0cf0393375b75ea13866d9c66727e54c2fc80/typing_extensions-4.16.0-py3-none-any.whl"
    sha256 "481caa481374e813c1b176ada14e97f1f67a4539ce9cfeb3f350d78d6370c2e8"
  end

  resource "typing-inspection" do
    url "https://files.pythonhosted.org/packages/de/0c/ea2544850a7c135e15033a5c7a8e7211136184b7ae63e2239d557c2b3019/typing_inspection-0.4.5-py3-none-any.whl"
    sha256 "bc210535442b39e1bf2805e0c7a17dfd6a4ace760c84c7f7d16245d23a6b1c39"
  end

  on_arm do
    resource "pydantic-core" do
      url "https://files.pythonhosted.org/packages/6f/8a/53d7448d3e0c3fd8fb30621ef493e5340d6779f80cba2d515fc81915f96e/pydantic_core-2.50.5-cp313-cp313-macosx_11_0_arm64.whl"
      sha256 "639a51931869c0594d8723b2f529c547db1aa33dc9571d001dc205d896170c08"
    end

    resource "pyyaml" do
      url "https://files.pythonhosted.org/packages/1f/c3/1536ad41fd962d3915f3f8252ecc7f91192ab15c3120ba72ff45e76b7077/pyyaml-6.0.4-cp313-cp313-macosx_11_0_arm64.whl"
      sha256 "9d4211f080920629a90c9e31c51e326fb70cfae38f18d4128b9913c23642bace"
    end
  end
  # <<< PYPI_RESOURCES <<<

  def install
    python = Formula["python@3.13"].opt_bin/"python3.13"
    system python, "-m", "venv", libexec

    wheelhouse = buildpath/"_wheelhouse"
    wheelhouse.mkpath
    resources.each do |res|
      res.fetch unless res.downloaded?
      res.verify_download_integrity(res.cached_download)
      cp res.cached_download, wheelhouse/File.basename(res.url)
    end

    # Install every pinned Layer-1 PyPI dependency strictly offline from staged resources
    # (including ruamel.yaml for YAML comment/anchor round-tripping and setuptools for
    # --no-build-isolation local installs). Never query live PyPI during `brew install`.
    offline_pip = [
      "install",
      "--no-cache-dir",
      "--no-index",
      "--find-links", wheelhouse,
      "--no-build-isolation",
    ]
    staged_dists = Dir[wheelhouse/"*.whl"] + Dir[wheelhouse/"*.tar.gz"]
    system libexec/"bin/pip", *offline_pip, "--no-deps", *staged_dists

    # Install Layer-1 monorepo packages from the single checked-out tag archive.
    system libexec/"bin/pip", *offline_pip, "--no-deps",
           "./packages/core[yaml-roundtrip]",
           "./packages/host",
           "./packages/cli"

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
    system opt_libexec/"bin/python", "-I", "-B", "-c", "import mpcore, mpcli, mphost, ruamel.yaml"
    system opt_libexec/"tcc-anchor/tcc-anchor", "--once", "--pre", "/usr/bin/true", "--", "/usr/bin/true"
  end
end
