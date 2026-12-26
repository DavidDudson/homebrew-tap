class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # The release archives hold ob, obd and ob-hook beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.18/overbridge-v2026.12.18-aarch64-darwin.tar.gz"
      sha256 "ba3e240219fcc746beba50b896afcf612806b8eafe5ec957919fac4f6e09c99f"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.18/overbridge-v2026.12.18-aarch64-linux.tar.gz"
        sha256 "2ba87a70bf7f1879f5351bdbbc7a145a474a4305f44f927a80ea2c09a4e75a8f"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.18/overbridge-v2026.12.18-x86_64-linux.tar.gz"
        sha256 "c0591df2768bc763c28b6533f4a5bbf6201b5197cab8594ce989c03bbcf1cb63"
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
