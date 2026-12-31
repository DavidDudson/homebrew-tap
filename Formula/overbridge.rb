class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # Release archives hold ob, obd, ob-hook and ob-gui beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.97/overbridge-v2026.12.97-aarch64-darwin.tar.gz"
      sha256 "8e1ac9f2d26376a6c7d3d4ce8c36c79d916580e1aefde400eab545498eda88ee"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.97/overbridge-v2026.12.97-aarch64-linux.tar.gz"
        sha256 "e0f2bc643364f2db620f9e290779b292efe58b5f74b770a1934e68d2708e4908"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.97/overbridge-v2026.12.97-x86_64-linux.tar.gz"
        sha256 "9e121eee2a0aa017a6584c44b6c0d3aedc865ef0e4bc5cd2dbd0d3f4c0d916f2"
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
    app = libexec/"Overbridge.app"
    if build.head? && OS.mac?
      system "packaging/macos/app.sh", libexec, libexec/"bin/ob-gui", "0.0.0"
    end
    inreplace app/"Contents/MacOS/Overbridge", "@BIN@", opt_bin if app.exist?
    dir = libexec
    dir = libexec/"bin" if build.head?

    # The binaries find share/overbridge from the real path of the overbridge command, so keep the folder whole.
    %w[ob obd ob-hook].each { |name| bin.install_symlink dir/name }
    bin.install_symlink dir/"ob" => "overbridge"
    bin.install_symlink dir/"ob-gui" if (dir/"ob-gui").exist?
  end

  def caveats
    app = opt_libexec/"Overbridge.app"
    app_note = if app.exist?
      "\nFor Finder, Spotlight, Launchpad and the Dock, copy the app once:\n  cp -R #{app} /Applications/\n"
    end

    <<~EOS
      Add to your shell profile, so generated hooks call the right command:
        export OVERBRIDGE_SELF=overbridge

      Upgrade with `overbridge upgrade`, then restart running Claude sessions.
      `overbridge gui` opens the window. On Linux it loads the system's Wayland or X11, xkbcommon,
      fontconfig, freetype and Vulkan libraries.
      Intel Macs have no release archive: `brew install --HEAD overbridge` builds from source.
      A --HEAD install on Linux has no window.
      #{app_note}
    EOS
  end

  test do
    assert_path_exists libexec/"share/overbridge/.claude-plugin/marketplace.json"
    # overbridge has no --version; the usage text proves the binary runs.
    assert_match "multi-repo workspaces", shell_output("#{bin}/overbridge --help 2>&1; true")
    assert_path_exists bin/"obd"
  end
end
