class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # The release archives hold ob, obd and ob-hook beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2.4.2/overbridge-v2.4.2-aarch64-darwin.tar.gz"
      sha256 "8e2205808c4beb36ac8042c1b543960ad3aca7cdb4e1a5e9b19426fce2650f84"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2.4.2/overbridge-v2.4.2-aarch64-linux.tar.gz"
        sha256 "c3fef82df9725d0466736c7afbbd3ac0e484c03276abc0ca717675a7b347cb11"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2.4.2/overbridge-v2.4.2-x86_64-linux.tar.gz"
        sha256 "40febefb51cd6f012191c1b2807c4e3b91232f863f6b72c5e618c396226e54dd"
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

      Upgrade with `brew upgrade overbridge`, then restart running Claude sessions.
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
