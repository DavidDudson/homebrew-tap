class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # Release archives hold ob, obd, ob-hook and ob-gui beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.93/overbridge-v2026.12.93-aarch64-darwin.tar.gz"
      sha256 "dcee9d42d0286915e28ed91b88df6f025b57ea9ec7dda71d6ea01cbf403d4afa"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.93/overbridge-v2026.12.93-aarch64-linux.tar.gz"
        sha256 "755823fed6381c4b92bc2c4367e77faa47beee71ba54dd74137249190a8355e3"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2026.12.93/overbridge-v2026.12.93-x86_64-linux.tar.gz"
        sha256 "363fd27aeac1f300dae00a743857fc1c0c76059c8baf49f024ff2e3efa736208"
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
