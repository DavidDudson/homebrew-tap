class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # The release archives hold ob, obd, ob-hook and ob-gui beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.71/overbridge-v2026.12.71-aarch64-darwin.tar.gz"
      sha256 "701e17b784562ae3ae599e7ea7e7edf2acceaa0a47ef5ccde1be45af47a2d611"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.71/overbridge-v2026.12.71-aarch64-linux.tar.gz"
        sha256 "58df05cf486f8d99d37b9e1018b646510665c9351519889dc421075acf226f41"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.71/overbridge-v2026.12.71-x86_64-linux.tar.gz"
        sha256 "b841f072ee3f3f861b9492ec56967e22b48e41303ea300583335972309cff06d"
      end
    end
  end

  head do
    url "https://github.com/DavidDudson/overbridge.git", branch: "main"
    depends_on "rust" => :build
    on_macos do
      depends_on "cmake" => :build
    end
  end

  depends_on "gh"
  depends_on "tmux"

  def install
    if build.head?
      ENV["OVERBRIDGE_VERSION"] = "HEAD"
      %w[ob obd ob-hook].each do |name|
        system "cargo", "install", *std_cargo_args(root: libexec, path: "crates/#{name}")
      end
      # Linux needs the window's development libraries, so a HEAD install builds it on macOS only.
      if OS.mac?
        system "cargo", "install", "--features", "gpui_platform/runtime_shaders",
               *std_cargo_args(root: libexec, path: "crates/ob-gui")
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
    bin.install_symlink dir/"ob-gui" if (dir/"ob-gui").exist?
  end

  def caveats
    <<~EOS
      Add to your shell profile, so generated hooks call the right command:
        export OVERBRIDGE_SELF=overbridge

      Upgrade with `overbridge upgrade`, then restart running Claude sessions.
      `overbridge gui` opens the window. On Linux it loads the system's Wayland or X11, xkbcommon,
      fontconfig, freetype and Vulkan libraries.
      Intel Macs have no release archive: `brew install --HEAD overbridge` builds from source.
      A --HEAD install on Linux has no window.
    EOS
  end

  test do
    assert_path_exists libexec/"share/overbridge/.claude-plugin/marketplace.json"
    # overbridge has no --version; the usage text proves the binary runs.
    assert_match "multi-repo workspaces", shell_output("#{bin}/overbridge --help 2>&1; true")
    assert_path_exists bin/"obd"
  end
end
