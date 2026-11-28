class Macavpn < Formula
  desc "Azure P2S VPN with Entra ID passkey sign-in through Tunnelblick"
  homepage "https://github.com/fichte/macavpn"
  url "https://github.com/fichte/macavpn/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "81e7c86c046a0f1512c320586b2a26498b648253ffeb26f4c727be08cb31ccb6"
  license "MIT"
  head "https://github.com/fichte/macavpn.git", branch: "main"

  depends_on :macos

  # Keep these in step with versions.mk in the macavpn repository.
  resource "openvpn" do
    url "https://swupdate.openvpn.net/community/releases/openvpn-2.7.8.tar.gz"
    sha256 "c070d1d2440b5a6fca6c2c68645c98cd492116ac36ef4f0946177115532c8e36"
  end

  resource "openssl" do
    url "https://github.com/openssl/openssl/releases/download/openssl-3.5.9/openssl-3.5.9.tar.gz"
    sha256 "603f5602e2eef00d77fbd429d34dcd5822bb301757a1bc9cdb24c670f1eb859a"
  end

  def install
    # scripts/build.sh uses a pinned tarball already in build/src instead of
    # downloading it (the build sandbox has no network).
    pinned = File.read("versions.mk")
    (buildpath/"build/src").mkpath
    %w[openvpn openssl].each do |name|
      r = resource(name)
      want = pinned[/^#{name.upcase}_VERSION\s*:=\s*(\S+)/, 1]
      odie "resource #{name} is #{r.version}, versions.mk pins #{want}" if r.version.to_s != want
      # Fetched and checksum-verified before install; fetch here would take a
      # download lock the build sandbox cannot create.
      cp r.cached_download, buildpath/"build/src/#{name}-#{r.version}.tar.gz"
    end
    system "make", "build"

    libexec.install "macavpn", "macavpn.py", "versions.mk", "certs", "scripts", "LICENSE"
    (libexec/"build/bin").install Dir["build/bin/*"]
    # Through opt/: pre-connect.sh keeps a path that survives upgrades.
    bin.write_exec_script opt_libexec/"macavpn"
  end

  def caveats
    <<~EOS
      macavpn needs Tunnelblick:
        brew install --cask tunnelblick

      Install the patched OpenVPN into Tunnelblick (asks for sudo), restart
      Tunnelblick, then import your Azure VPN profile:
        macavpn install
        macavpn import ~/Downloads/azurevpnconfig.xml

      After an upgrade that changes the OpenVPN or OpenSSL version, run
      macavpn install and macavpn import again.
    EOS
  end

  test do
    assert_match "usage: macavpn", shell_output("#{bin}/macavpn help")
    openvpn_version = resource("openvpn").version
    assert_match "OpenVPN #{openvpn_version}", shell_output("#{libexec}/build/bin/openvpn --version")
    # Runs as root under Tunnelblick: no library from the user-writable prefix.
    linked = shell_output("otool -L #{libexec}/build/bin/openvpn").lines.drop(1).join
    refute_match HOMEBREW_PREFIX.to_s, linked
  end
end
