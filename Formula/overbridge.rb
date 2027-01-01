class Overbridge < Formula
  desc "Workspace orchestrator for Claude Code agents"
  homepage "https://github.com/DavidDudson/overbridge"
  license "GPL-3.0-or-later"

  # Release archives hold ob, obd, ob-hook and ob-gui beside share/overbridge. Intel Macs have no archive: use --HEAD.
  stable do
    on_macos do
      depends_on arch: :arm64
      url "https://github.com/DavidDudson/overbridge/releases/download/v2027.1.3/overbridge-v2027.1.3-aarch64-darwin.tar.gz"
      sha256 "08ce43a37b29b1dfcbf6ae8e98692d881f30a12dd6d8336436021d7ddcfe78e9"
    end

    on_linux do
      on_arm do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2027.1.3/overbridge-v2027.1.3-aarch64-linux.tar.gz"
        sha256 "b01f892ac346d64bb52c94d8246e1f692dcb2da76c865ada5f8938c0818c157e"
      end
      on_intel do
        url "https://github.com/DavidDudson/overbridge/releases/download/v2027.1.3/overbridge-v2027.1.3-x86_64-linux.tar.gz"
        sha256 "0b509eecf17f5ffbc9e9981c774f78ae641e0d3f8354e079af6d8c75f8493a98"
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
