# fichte/homebrew-macavpn

Homebrew tap for [macavpn](https://github.com/fichte/macavpn): Azure
Point-to-Site VPN with Microsoft Entra ID sign-in (passkeys included) through
Tunnelblick on macOS.

```sh
brew install --cask tunnelblick
brew tap fichte/macavpn
brew trust --formula fichte/macavpn/macavpn   # Homebrew 7 asks before using a third-party tap
brew install fichte/macavpn/macavpn
macavpn install                    # asks for your password (sudo)
# quit and restart Tunnelblick
macavpn import ~/Downloads/azurevpnconfig.xml
```

Then click Connect in the Tunnelblick menu. `brew install` builds OpenSSL and
the patched OpenVPN from source, which takes a few minutes.

When `versions.mk` in macavpn changes, update the `openvpn` and `openssl`
resources in `Formula/macavpn.rb` to the same versions; the install stops if
they differ.
