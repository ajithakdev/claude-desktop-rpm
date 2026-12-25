# Security policy

## What the script trusts

The script downloads Claude Desktop only from Anthropic's own repository at `downloads.claude.ai` and refuses to install unless every check passes:

1. Anthropic's signing key has the fingerprint `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE`, the one Anthropic publishes in its [Linux install docs](https://code.claude.com/docs/en/desktop-linux).
2. The repository metadata has a good signature from that key or one of its subkeys (gpg's `VALIDSIG` must name it as the primary key), not just from any key that came in `key.asc`. The script verifies `InRelease`, or `Release` with its detached `Release.gpg` signature if `InRelease` returns HTTP 404 or fails to verify (Anthropic once published an `InRelease` that gpg calls BAD next to a good `Release.gpg`). `Release.gpg` must pass every check on its own; if it does not after three downloads, the update stops and shows both errors. Other download errors or a failed signature stop the update. A signature from an expired or revoked key is refused.
3. The verified metadata has a `Valid-Until` date and is not past it, so an old signed index can only be replayed while it is still valid. Within that window the script also refuses to install a version older than the one you have (`update --force` overrides).
4. The `Packages` index matches the checksum in the verified metadata.
5. The `.deb` matches the checksum in `Packages`.

Automatic updates run the same checks. An update downloaded while Claude is open is verified before it is staged, and staged updates live in your own `~/.local`, so only your user can change them.

The app installs into your home directory and runs without root; the script refuses to run as root. Only `cowork` uses sudo: it installs QEMU, edk2-ovmf and virtiofsd with dnf, writes `/etc/modules-load.d/vhost_vsock.conf`, loads `vhost_vsock` and adds you to the `kvm` group. On openSUSE Tumbleweed it uses zypper and openSUSE's package names instead, and links the firmware into `/usr/share/OVMF`, where the app looks for it ([files it writes](RESOURCES-AND-GUIDE.md#files-it-writes)). It is opt-in and never runs on its own. `links` also uses sudo, for one file: it writes `/usr/local/bin/xdg-open` (no package owns `/usr/local`), which drops `CHROME_DESKTOP` only when it is Claude's and then runs `/usr/bin/xdg-open`. It refuses to replace an `xdg-open` it did not write. `uninstall` never uses sudo, so it prints the `sudo rm` line instead.

`self-update` replaces the script itself with the latest GitHub release of this repo. It refuses a file that doesn't match the `SHA256SUMS` published with that release, or that bash can't parse. Both files come from the same release, so the checksum catches a broken or partial download; the trust is the same as your first download of the script (HTTPS from github.com and this repo's account). It only runs when you type it; the timer never updates the script.

The daily update timer installs new versions without asking, after the same checks. Turn it off with `claude-desktop-rpm auto-update off`.

## Supported versions

Only the latest release gets fixes.

## Reporting a vulnerability

Don't open a public issue. Use [private vulnerability reporting](https://github.com/ajithakdev/claude-desktop-rpm/security/advisories/new) on this repo.

Problems in Claude Desktop itself go to Anthropic: https://www.anthropic.com/responsible-disclosure-policy
