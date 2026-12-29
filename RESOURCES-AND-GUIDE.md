# claude-desktop-rpm: resources and guide

Every link for the Claude Desktop Fedora installer, what it is for, and how to run it. Passwords and keys are never written here.

## TL;DR

- One Bash script installs Anthropic's official Claude Desktop (Linux beta) on Fedora into `~/.local`, after checking Anthropic's signature and checksums.
- Updates arrive by themselves every day. If Claude is open, the update waits and installs the next time you open it.
- Something wrong? Run `claude-desktop-rpm doctor`. It says what to fix.
- Cowork needs `claude-desktop-rpm cowork` once, then log out and in.
- Claude Desktop is Anthropic's proprietary app. Chat works on the Free plan; Claude Code and Cowork need Pro, Max, Ultra, Team or Enterprise.
- Releases: push a `vX.Y.Z` tag; the Release workflow tests and publishes it (steps below).

## Links and what each one is for

### Public

| Link | Use it for |
| --- | --- |
| https://github.com/ajithakdev/claude-desktop-rpm | Source code and installation instructions |
| https://github.com/ajithakdev/claude-desktop-rpm/releases | Releases; each one has the script attached |
| https://github.com/ajithakdev/claude-desktop-rpm/releases/latest/download/claude-desktop-rpm.sh | Direct download of the latest script |
| https://code.claude.com/docs/en/desktop-linux | Anthropic's official Linux docs (Debian and Ubuntu) |

### Where it's posted

| Link | Use it for |
| --- | --- |
| https://fedoramagazine.org/installing-the-official-claude-desktop-linux-beta-on-fedora-linux/ | Fedora Magazine article (published 2026-11-13) |
| https://dev.to/ajithakdev/how-i-install-claude-desktop-on-fedora-44-the-official-linux-build-no-root-5gcc | The article (original; Medium and Hashnode point back to it) |
| https://medium.com/@ajithakdev/how-i-install-claude-desktop-on-fedora-44-the-official-linux-build-no-root-adca95163f6a | Article copy on Medium |
| https://ajithakdev.hashnode.dev/install-claude-desktop-fedora | Article copy on Hashnode |
| https://discussion.fedoraproject.org/t/205947 | Fedora Discussion thread: answer user questions here |
| https://discussion.fedoraproject.org/t/205949 | Fedora Magazine article proposal and editor review |
| https://alternativeto.net/software/claude-desktop-rpm/ | AlternativeTo listing (in the free review queue) |

### Behind the scenes

| Link | Use it for |
| --- | --- |
| https://github.com/ajithakdev/claude-desktop-rpm/actions | CI: ShellCheck and the end-to-end install, every push and every Monday |
| https://downloads.claude.ai/claude-desktop/apt/stable | Anthropic's package repository |
| https://downloads.claude.ai/claude-desktop/key.asc | Anthropic's signing key (fingerprint `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE`) |

## Accounts

| Service | Account | Role |
| --- | --- | --- |
| GitHub | `ajithakdev` | Owner |

## User guide

1. **Install.** Download the script from the latest release, then run `./claude-desktop-rpm.sh install`. Open Claude from the app menu and sign in.
2. **Check setup.** Run `claude-desktop-rpm doctor` and follow any fix it prints.
3. **Dark mode.** Pick System in Claude's settings. It follows GNOME's style each time Claude starts; after switching styles, quit and reopen Claude.
4. **Update now.** Quit Claude (tray icon > Quit), then run `claude-desktop-rpm update`. Normally you don't need to: the daily check does it.
5. **Cowork** (paid plans only). Run `claude-desktop-rpm cowork`, then log out and in.
6. **Second account.** Run `claude-desktop-rpm profile add work`, open "Claude (work)" from the app menu and sign in. Both windows can be open at once. Links from the browser go to the profile you opened last. `profile remove work` takes the menu entry away; its chats stay in `~/.config/Claude-work`. Each profile has its own tray icon and they look the same; open the tray menu to see which account it is (it shows the plan). Cowork in a profile downloads its own VM image into that profile's folder (about 12 GB).
7. **Remove.** Quit Claude, then run `claude-desktop-rpm uninstall`. Your chats and sign-in stay in `~/.config/Claude`.

## Admin guide

| Job | How |
| --- | --- |
| Install dependencies | `sudo dnf install curl gnupg2 binutils tar` (openSUSE: `sudo zypper install curl gpg2 gawk binutils tar`) |
| Force reinstall | `claude-desktop-rpm update --force` |
| Update the script itself | `claude-desktop-rpm self-update` (the daily timer only updates the app) |
| See the script's and the app's version | `claude-desktop-rpm version` |
| Auto-update on, off, state | `claude-desktop-rpm auto-update on`, `off`, or no argument |
| See the next update check | `systemctl --user list-timers claude-desktop-rpm-update.timer` |
| Update log | `journalctl --user -u claude-desktop-rpm-update` |
| Lint | `shellcheck claude-desktop-rpm.sh tests/*.sh` |
| Attack tests | `tests/mock-repo.sh` (fake repository on 127.0.0.1: tampered signatures, checksums, expiry, downgrade) |
| Test end to end | `tests/e2e.sh` (installs into a temp folder, never touches `~/.local`) |
| Fedora rules | `tests/guidelines.sh` (packaging, licensing and Magazine writing rules, offline) |
| Sandbox test | `tests/sandbox.sh` (fresh Fedora 44 container: install, uninstall, cowork; needs podman) |
| Manual checklist | [docs/TESTING.md](docs/TESTING.md) |
| Upstream canary | `.github/workflows/canary.yml` runs the script's own repository checks against Anthropic's live repo every 3 hours. A new or changed failure sends a high-priority ntfy push (topic in the `NTFY_TOPIC` secret) and opens or comments on an issue labelled `canary`; the next passing run closes it. Run it now: `gh workflow run canary.yml`, or Actions > Canary > Run workflow. Test the phone push only: `gh workflow run canary.yml -f test_alert=true` (or tick "test_alert" in Run workflow). Locally: `.github/scripts/canary.sh /tmp/report.txt` |
| Review a PR | [docs/REVIEW.md](docs/REVIEW.md): check table with evidence for outside PRs, then the Pre-merge checklist comment |
| Release | Tick docs/TESTING.md. Move Unreleased in CHANGELOG.md to `## [X.Y.Z] - date`, set `VERSION=X.Y.Z` in `claude-desktop-rpm.sh`, commit `chore: release vX.Y.Z` on main, then `git tag vX.Y.Z && git push origin vX.Y.Z`. The Release workflow reruns every check, then publishes the release with the script, `SHA256SUMS` and that CHANGELOG section as notes |
| Versions | Patch for fixes (security fixes ship the same day), minor for new commands or features |

## Behind a proxy or a strict firewall

The script makes HTTPS connections (port 443) to these hosts:

| Host | Used by |
| --- | --- |
| `downloads.claude.ai` | `install`, `update` and the daily timer: signing key, repository index and the package |
| `github.com` | `self-update`, and downloading the script the first time |
| `release-assets.githubusercontent.com` | The same two: GitHub redirects release downloads here, so allowing only `github.com` is not enough |

The app itself needs more hosts than these, and `cowork` installs packages from your distribution's repositories with `dnf` or `zypper`, which have their own proxy settings.

**Commands you run yourself.** Every download uses curl, which honors the lowercase `https_proxy` variable. Replace the address with your proxy's:

```bash
export https_proxy=http://proxy.example.com:3128
claude-desktop-rpm update
```

**The daily timer.** It runs as a systemd user service, so it doesn't see variables you export in a terminal. Give the service its own copy with `systemctl --user edit claude-desktop-rpm-update.service`, add these lines and save:

```ini
[Service]
Environment=https_proxy=http://proxy.example.com:3128
```

Then test it with `systemctl --user start claude-desktop-rpm-update.service` and read the log with `journalctl --user -u claude-desktop-rpm-update`.

**When the computer is offline.** The check fails, nothing changes on disk and the log says "could not download signing key". The timer tries again at its next daily run, not as soon as the network is back. `Persistent=true` only makes up for a run that was missed because the computer was off or you were logged out. To check sooner, run `claude-desktop-rpm update`.

## Files it writes

| Path | What |
| --- | --- |
| `~/.local/lib/claude-desktop/` | The app, unmodified |
| `~/.local/lib/claude-desktop.staged/` | An update waiting for the next launch (only while one waits) |
| `~/.local/bin/claude-desktop` | Launcher: dark mode, staged updates, `--profile NAME` |
| `~/.local/lib/claude-desktop-rpm/xdg-open` | Opens links from Claude without Claude's `CHROME_DESKTOP`, so the browser keeps its own dock icon (older app builds) |
| `/usr/local/bin/xdg-open` | Written by `links` (sudo). The same fix for newer app builds, which only run programs from root-owned folders. Remove with `sudo rm /usr/local/bin/xdg-open` |
| `~/.local/bin/claude-desktop-rpm` | This script |
| `~/.local/share/bash-completion/completions/claude-desktop-rpm` | Tab completion for the script's commands in Bash |
| `~/.local/bin/ccd` | Anthropic's `ccd` helper, linked from the app |
| `~/.local/share/applications/com.anthropic.Claude.desktop` | Menu entry and `claude://` handler (sign-in needs it) |
| `~/.local/share/mime/packages/com.anthropic.Claude.xml` | File types (`.mcpb`, `.skill`) |
| `~/.local/share/icons/hicolor/*/apps/claude-desktop.png` | Icons |
| `~/.local/share/gnome-shell/search-providers/`, `~/.local/share/dbus-1/services/` | GNOME search provider |
| `~/.config/systemd/user/claude-desktop-rpm-update.{service,timer}` | Daily update check |
| `~/.local/share/applications/com.anthropic.Claude-NAME.desktop` | One menu entry per profile (`profile add NAME`) |
| `~/.config/claude-desktop-rpm/last-profile` | The profile opened last, so `claude://` links reach it |
| `~/.config/Claude-NAME/` | A profile's chats and sign-in (uninstall keeps it) |
| `~/.config/claude-desktop-rpm/no-auto-update` | Present only after `auto-update off` |
| `~/.config/Claude/` | Your chats and sign-in (the app's own; uninstall keeps it) |
| `/etc/modules-load.d/vhost_vsock.conf` | Written by `cowork` only (sudo). It also installs packages and adds you to the `kvm` group; on Fedora nothing under `/usr` is changed. |
| `/usr/share/OVMF/OVMF_CODE.fd`, `/usr/share/OVMF/OVMF_VARS.fd` | openSUSE only: `cowork` (sudo) links them to the firmware in `/usr/share/qemu`, because the app looks for its firmware only in `/usr/share/OVMF`. It leaves files or links it didn't make alone. Remove with `sudo rm /usr/share/OVMF/OVMF_CODE.fd /usr/share/OVMF/OVMF_VARS.fd && sudo rmdir /usr/share/OVMF` |

## When something goes wrong

| Problem | Fix |
| --- | --- |
| Not sure what's wrong | `claude-desktop-rpm doctor` |
| Reporting a bug | Paste `claude-desktop-rpm doctor --report` into the issue; paths, emails and IDs are scrubbed, but read it first |
| Missing tools | `sudo dnf install curl gnupg2 binutils tar coreutils` (openSUSE: `sudo zypper install curl gpg2 gawk binutils tar coreutils`) |
| "Claude Desktop is running" | Quit from the tray icon, then rerun. No tray icon on GNOME: see the next row |
| Ctrl+Alt+Space (Quick Entry) does nothing on GNOME Wayland | A bug in the app itself ([anthropics/claude-code#89160](https://github.com/anthropics/claude-code/issues/89160)), with or without profiles. Use the tray icon > Open Quick Entry instead |
| Browser windows show under Claude's dock icon, "Open Claude" after sign-in does nothing, or Claude became your default browser | Claude started the browser and it took Claude's identity. Quit the browser, run `claude-desktop-rpm links` once (sudo), then sign in again. If Claude is your default browser, set yours again in Settings > Apps > Default Apps |
| GNOME keeps asking to "Add Keyboard Shortcuts" (Ctrl+Alt+Space) | The prompt comes from the app (Quick Entry asks GNOME for a global shortcut). The launcher skips that request on GNOME since the shortcut never fires there; run `claude-desktop-rpm update --force` once for the new launcher |
| No tray icon on GNOME | `gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com`. If that says it doesn't exist, first `sudo dnf install gnome-shell-extension-appindicator` (in a real terminal) and log out and in |
| System theme stays light | Run `claude-desktop-rpm update --force` once to get the new launcher, then reopen Claude |
| App says "Update available" | Its link points to apt. Ignore it, or quit Claude and run `claude-desktop-rpm update` |
| Signed out on every launch | Your keyring is missing or locked: `sudo dnf install gnome-keyring` and unlock it |
| "With no system keyring ..." on sway, Hyprland or another desktop Electron doesn't know, although a keyring (gnome-keyring, oo7, KeePassXC) runs | The app finds the keyring there but doesn't trust its own pick, so sign-in is not kept. Run `claude-desktop-rpm update --force` once for the launcher that passes `--password-store=gnome-libsecret`, then reopen Claude |
| Claude freezes while a "create a keyring password" prompt is open (COSMIC, or any desktop that just got `gnome-keyring`) | Expected on the first launch after installing a keyring: set the password and Claude carries on. Sign-in is kept |
| Quick Entry hotkey does nothing on Wayland | Install your desktop's portal backend (`xdg-desktop-portal-gnome` or `-kde`). COSMIC's portal has no global shortcuts yet: use the tray icon > Open Quick Entry |
| Claude is missing from the menu or the tray on Cinnamon right after installing | Log out and back in, or reboot, once. Cinnamon may only show the new menu entry and tray icon in a fresh session ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)) |
| Black window on KDE Plasma | Claude is waiting on KDE Wallet. Run `claude-desktop-rpm doctor`; if it warns about KDE Wallet, `sudo dnf install kf6-kwallet`, log out and in, or start Claude with `claude-desktop --password-store=basic` (sign-in is then stored unencrypted) |
| Whole UI in a monospace font on KDE Plasma | App bug with Interface font set to System (GNOME is fine). In Settings, Appearance, pick Anthropic Sans for Interface font and Anthropic Serif or Match interface for Response font |
| `/dev/kvm` missing | Turn on SVM or VT-x in your BIOS |
| "Hardware acceleration disabled" after a reboot | Claude was open at shutdown. Turn it back on from Claude's Help menu and restart Claude |
| Cowork fails right after setup | Log out and back in so the `kvm` group applies |
| "index expired" | Anthropic's index is past its `Valid-Until` date; try again later |
| Verification fails | The script stops on a wrong key, bad signature or checksum. Don't work around it; open an issue |

## More detail

- [README.md](README.md): what the script does, Fedora fixes, verification, limits
- [docs/TESTING.md](docs/TESTING.md): release checklist
- [docs/REVIEW.md](docs/REVIEW.md): how a PR is reviewed before merge
- [CHANGELOG.md](CHANGELOG.md): what changed in each release
- [SECURITY.md](SECURITY.md): what the script trusts and how to report a problem
- [.github/CONTRIBUTING.md](.github/CONTRIBUTING.md): how to test a change
