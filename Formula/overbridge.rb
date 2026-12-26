class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # The release archives hold ob, obd and ob-hook beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.19/overbridge-v2026.12.19-aarch64-darwin.tar.gz"
      sha256 "de0fbf20e50dd871f573d587acc8bef45ec843dd35b24bcdd641167edbed5bbb"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.19/overbridge-v2026.12.19-aarch64-linux.tar.gz"
        sha256 "c18327b5c22706479940d99f3083388eb7c55792a3726f8df2ead3f35de2df50"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.19/overbridge-v2026.12.19-x86_64-linux.tar.gz"
        sha256 "33202c8e0fdd1166030cc4b48d2ed5e98d996f88d99de0875f50e5f3bfe179ec"
      end
    end
  end

  head do
    url "https://github.com/DavidDudson/overbridge.git", branch: "main"
    depends_on "rust" => :build
  end

  depends_on "gh"
  depends_on "tmux"

  def install
    if build.head?
      ENV["OVERBRIDGE_VERSION"] = "HEAD"
      %w[ob obd ob-hook].each do |name|
        system "cargo", "install", *std_cargo_args(root: libexec, path: "crates/#{name}")
      end
      (libexec/"share/overbridge").install ".claude-plugin", "plugin", "plugin-review", "mods",
                                           "config.schema.json", "overbridge.schema.json"
    else
      libexec.install Dir["*"]
    end
    dir = libexec
    dir = libexec/"bin" if build.head?

    # The binaries find share/overbridge from the real path of the overbridge command, so keep the folder whole.
    %w[ob obd ob-hook].each { |name| bin.install_symlink dir/name }
    bin.install_symlink dir/"ob" => "overbridge"
  end

  def caveats
    <<~EOS
      Add to your shell profile, so generated hooks call the right command:
        export OVERBRIDGE_SELF=overbridge

      Upgrade with `overbridge upgrade`, then restart running Claude sessions.
      Intel Macs have no release archive: `brew install --HEAD overbridge` builds from source.
    EOS
  end

  test do
    assert_path_exists libexec/"share/overbridge/.claude-plugin/marketplace.json"
    # overbridge has no --version; the usage text proves the binary runs.
    assert_match "multi-repo workspaces", shell_output("#{bin}/overbridge --help 2>&1; true")
    assert_path_exists bin/"obd"
  end
end
