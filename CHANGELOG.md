# Changelog

All notable changes to claude-desktop-rpm. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.6.0] - 2026-12-30

### Added
- Tab completion in Bash: `claude-desktop-rpm <Tab>` lists the commands, what each one takes (such as `update --force` or `doctor --report`), and your own profiles after `profile remove`. `install` and `update` write it and `uninstall` removes it ([#16](https://github.com/ajithakdev/claude-desktop-rpm/issues/16)).
- `version` prints the script's own version on a new first line, above the `installed:` line, and `doctor --report` shows it next to the script's checksum ([#43](https://github.com/ajithakdev/claude-desktop-rpm/issues/43)).

### Fixed
- A link opened from Claude could hang and keep a CPU core busy when another folder came before the script's own on `PATH`, as with `fnm`. The script's `xdg-open` then kept starting itself; it now calls `/usr/bin/xdg-open` directly. To get it right away, run `claude-desktop-rpm self-update`, quit Claude, then run `claude-desktop-rpm update --force`; after `self-update` alone it comes with the next Claude Desktop version ([#66](https://github.com/ajithakdev/claude-desktop-rpm/issues/66)).
- On aarch64, `cowork` and `doctor` explain that Cowork is not supported yet instead of suggesting x86 packages ([#24](https://github.com/ajithakdev/claude-desktop-rpm/issues/24)).

## [1.5.1] - 2026-12-25

### Added
- The guide says to log out or reboot once if Claude is missing from the menu or tray on Cinnamon right after installing ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)).

### Changed
- While Anthropic's `InRelease` file has a broken signature, `install` and `update` now say that `Release.gpg` was checked instead and is valid. The old line, "warning: InRelease signature check failed; trying Release.gpg", read like a failure although the update was verified ([#57](https://github.com/ajithakdev/claude-desktop-rpm/pull/57)).

### Fixed
- `install` and `update` could stop with "Release.gpg signature check failed" when they ran while Anthropic was publishing, because `Release` and `Release.gpg` are uploaded one after the other. The script now fetches the pair up to 3 times, each time with the full signature check, and then says to try again in a few minutes ([#40](https://github.com/ajithakdev/claude-desktop-rpm/issues/40)).
- The README no longer says that Anthropic has announced support for other distributions; its docs list only Debian-based ones.

## [1.5.0] - 2026-12-24

### Added
- `doctor` on KDE Plasma checks that KWallet (`kwalletd6` or `kwalletd5`) is running or can be started on the session bus. Without it Claude can open to a black window while it waits on the wallet, so `doctor` now warns and suggests installing KWallet or starting Claude with `--password-store=basic` ([#47](https://github.com/ajithakdev/claude-desktop-rpm/issues/47)).
- A canary workflow runs the script's repository checks against Anthropic's repo every 3 hours and alerts the maintainer through ntfy and a `canary` issue when an install would fail, so upstream changes like [#35](https://github.com/ajithakdev/claude-desktop-rpm/issues/35) are caught before users report them ([#39](https://github.com/ajithakdev/claude-desktop-rpm/issues/39)).
- `doctor --report` prints one block to paste into a bug report: OS, desktop, GPU, versions, the doctor checks, whether Claude runs with the narrowed PATH, and the app log's recent errors, warnings and sign-in steps. Home paths, emails, IDs, tokens and URL queries are scrubbed. The bug report form asks for it (#25).
- The guide covers proxies and strict firewalls: the hosts to allow, `https_proxy` for commands and for the daily timer, and what the timer does while offline ([#23](https://github.com/ajithakdev/claude-desktop-rpm/issues/23)).

### Fixed
- On sway, Hyprland and other desktops Electron doesn't recognize, Claude warned "With no system keyring" and signed you out on every restart although a keyring ran. The launcher now passes `--password-store=gnome-libsecret` everywhere but KDE. Where gnome-keyring is installed but locked or not yet created, Claude may now ask once to unlock or create the keyring ([#46](https://github.com/ajithakdev/claude-desktop-rpm/pull/46)).
- openSUSE setup instructions and the missing-tools hint now include `gawk`, which provides `awk` on fresh Tumbleweed containers ([#41](https://github.com/ajithakdev/claude-desktop-rpm/issues/41)).

## [1.4.1] - 2026-12-19

### Fixed
- Install and update stopped with "InRelease signature check failed" when Anthropic's repository published an `InRelease` that gpg calls BAD, although its `Release.gpg` was good. After a failed `InRelease` the script now tries `Release` with `Release.gpg`, with the same pinned key, date and checksum checks, and shows both errors if that fails too ([#49](https://github.com/ajithakdev/claude-desktop-rpm/issues/49)).

## [1.4.0] - 2026-12-05

### Added
- openSUSE Tumbleweed ([#17](https://github.com/ajithakdev/claude-desktop-rpm/issues/17)): the script uses zypper and openSUSE's package names, and `cowork` links openSUSE's firmware into `/usr/share/OVMF`, where the app looks for it. Leap takes the same path but is untested beyond a Leap 16.0 container. Fedora is unchanged.

### Fixed
- Install and update stopped with "InRelease signature check failed" once Anthropic's repository began answering HTTP 404 for `InRelease`. On a 404 the script now checks `Release` against its detached `Release.gpg`, with the same pinned key, date and checksum checks ([#35](https://github.com/ajithakdev/claude-desktop-rpm/issues/35)).
- `doctor` lists the GNOME search provider only on GNOME, instead of an "ok" line on KDE and other desktops ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)).
- `doctor` on COSMIC no longer suggests installing the GNOME or KDE portal for the Quick Entry hotkey. COSMIC's portal has no global shortcuts yet, so it points to the tray icon instead ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)).
- The guide explains that Claude waits while a new keyring asks for its password on first launch ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)).

### Changed
- docs/REVIEW.md: how PRs are reviewed, adapted from FlatPark's review runbook. Outside PRs get a check table with evidence, hard fails and a "not covered" list, then the Pre-merge checklist.
- README: the stats and release cards redraw four times a day instead of once, so they trail the Downloads badge by hours, not a day. The caption says why the badge reads higher (it also counts `SHA256SUMS` downloads).
- README: the Credits name the people who reported, fixed and tested the InRelease 404 ([#35](https://github.com/ajithakdev/claude-desktop-rpm/issues/35)).
- README: shorter Install, Root and Profiles text, the install command no longer runs off the edge, the badges fit on one row, and Fedora 45 is listed as tested.

## [1.3.1] - 2026-11-19

### Changed
- README: Fedora 45 confirmed in a fresh container (install, Cowork, uninstall), with Cinnamon and openSUSE Tumbleweed reports and their testers in the Credits.

### Fixed
- Signing in could stall at "Finish sign-in in the Claude app" when the browser wasn't already open, and the browser showed up under Claude's dock icon again. Some newer Claude Desktop builds (Anthropic turns this on per user) run programs only from root-owned folders, so they skipped the launcher's `xdg-open` from 1.3.0, and the browser inherited Claude's `CHROME_DESKTOP`. A browser that thinks it is Claude also thinks it handles `claude://`, so it never handed the sign-in back. This hits Chromium-based browsers (Chromium, Chrome, Brave, Edge); Firefox ignores `CHROME_DESKTOP`. Run `claude-desktop-rpm links` once: it writes one small `/usr/local/bin/xdg-open` (asks for sudo) where those builds look, and `doctor` warns until you do.

## [1.3.0] - 2026-11-14

### Added
- `self-update`: replaces the script with the latest release after checking it against that release's `SHA256SUMS`. Until now, getting new commands such as `profile` meant downloading the script again by hand.

### Changed
- Rewrote the README. It links the Fedora Magazine article, shows real install and `doctor` output, and lists the verification steps in the order the script runs them.

### Fixed
- A browser opened from a link in Claude (for example the update notice) showed up as Claude: its windows sat under Claude's dock icon, and its "make default browser" button made Claude your default browser. Electron passes its `CHROME_DESKTOP` to every program it opens, so the launcher now opens links through a small `xdg-open` that drops it. If this already happened to you, set your browser as default again in Settings > Apps > Default Apps.
- GNOME no longer shows an "Add Keyboard Shortcuts" prompt for Ctrl+Alt+Space every time Claude (or a second profile) starts. The launcher skips the app's request for that shortcut on GNOME, where it never fired anyway.

## [1.2.0] - 2026-11-10

### Added
- `profile add NAME`, `profile remove NAME` and `profile list`: run a second Claude account side by side, each with its own menu entry and data folder (`~/.config/Claude-NAME`). The launcher passes Chromium's `--user-data-dir`; Anthropic's files are untouched. Browser links go to the profile opened last.

### Changed
- README: a Support section with Ko-fi and a UPI ID, and a Sponsor button for both.
- README: a daily release card (version, newest Claude Desktop, tested desktops), a stats card with daily bars for stars and downloads, round profile pictures in Credits, a Follow badge in place of Stars, and a short list of my other projects.
- KDE Plasma 6.7 is listed as reported working (#2), and the guide has a fix for the app's monospace UI font on KDE.
- The FAQ no longer lists dictation as missing; it works in Claude Desktop 3.6556.2 on Fedora.
- README: a Downloads badge is back next to Stars (its total also counts `SHA256SUMS` downloads, a few percent), the nav links Commands, and the intro is tighter.
- The README is about half as long: each fact appears once, troubleshooting lives in the guide, and a terminal image of a real install and `doctor` run replaces the old screenshot at the top (the screenshot is still there, folded under Install).
- A daily stats card shows stars over time and script downloads per release, in light and dark.

## [1.1.3] - 2026-10-27

To upgrade, download the new script and run `./claude-desktop-rpm.sh install` once; the daily timer updates the app, not this script. If you ran `cowork` before, run `claude-desktop-rpm cowork` again to put Fedora's firmware links back (`rpm -V edk2-ovmf` then prints nothing).

### Fixed
- `cowork` no longer replaces the firmware links in `/usr/share/OVMF`. Fedora's `edk2-ovmf` package already ships them, and the old step made `rpm -V edk2-ovmf` fail. If an older release changed them, `cowork` puts the packaged links back with `dnf reinstall edk2-ovmf`, and `doctor` warns until it does (#8). Found while following the Fedora Magazine writing guidelines during the editors' review.
- `uninstall` now rebuilds the file-type and icon caches, so `.mcpb` and `.skill` files no longer stay registered to Claude after it is removed.

### Added
- `tests/guidelines.sh`: checks the script and docs against Fedora's rules (no changes under `/usr`, Fedora packages only, licensing and AI disclosure, Fedora Magazine writing style, working links).
- `tests/sandbox.sh`: installs, uninstalls and runs `cowork` in a fresh Fedora 44 container as a normal user. CI runs both.
- The script carries an SPDX license header.

### Changed
- The README has a "What it changes on your system" section, and a FAQ entry for the "Hardware acceleration disabled" notice after a reboot.
- The README says which Claude plan each feature needs (Chat on Free; Claude Code and Cowork on paid plans) and that Claude Desktop is proprietary software from Anthropic (#9). Requested by Fedora Magazine editors Richard England and Justin Wheeler.

## [1.1.2] - 2026-10-25

### Fixed
- `install` no longer tells you to enable the AppIndicator extension when it is already on. The check sometimes failed because of how its pipe was written, so `doctor` and `install` could disagree.

## [1.1.1] - 2026-10-25

Security release (#7). To upgrade from 1.1.0, download the new script and run `./claude-desktop-rpm.sh install` once. The daily timer updates the app, not this script.

### Added
- `tests/mock-repo.sh`: attack tests that run full installs against a fake repository with tampered signatures, checksums, expiry dates and versions. CI runs them on every PR.
- Releases are published by a workflow when a `vX.Y.Z` tag is pushed. Each release attaches a `SHA256SUMS` file for the script.

### Fixed
- Security: the repository index now has to be signed by Anthropic's pinned key itself. Before, the script checked that `key.asc` contained that key but accepted a signature from any key in the file, so a tampered `key.asc` with a second key could sign a fake index. Reported by Marko Jokinen on Fedora Discussion.
- A signature from an expired or revoked Anthropic key is refused, and so is an index without a `Valid-Until` date.
- `update` refuses to install an older version than the one installed, so a replayed index can't roll the app back. `update --force` still can.
- Downloads time out on dead connections instead of hanging the update timer, and never follow a redirect off HTTPS.

## [1.1.0] - 2026-10-24

### Added
- Automatic updates. A daily systemd user timer checks Anthropic's repository. If Claude is closed, the update installs right away; if it is open, the update is downloaded and verified, then installed the next time you open Claude. Turn it off with `auto-update off`.
- `doctor` checks the install, tray icon, keyring, Quick Entry hotkey and every Cowork requirement, and prints the fix for each problem.
- Anthropic's GNOME search provider is installed, so Claude sessions show up in the Activities search.
- `install` tells you how to turn on GNOME's AppIndicator extension when it is off, since Claude's tray menu holds Quit.
- The script copies itself to `~/.local/bin/claude-desktop-rpm`.
- `tests/e2e.sh` installs from Anthropic into a temporary folder and checks every command, including an update that arrives while Claude is open. CI runs it on each push and every Monday.
- `docs/TESTING.md`: the release checklist.

### Fixed
- The System theme now follows GNOME's dark style. Electron ignores that setting and reads only the GTK theme name, so the launcher sets `GTK_THEME=Adwaita:dark` when GNOME is dark.

### Security
- Installs and updates now refuse an `InRelease` index that is past its `Valid-Until` date, so an old signed index can't be replayed to keep you on an old version.
- The script refuses to run as root.

## [1.0.0] - 2026-10-24

### Added
- `install` and `update`: download Claude Desktop from Anthropic's signed repository, check the signing key, signature and both checksums, and unpack it into `~/.local`. No root needed.
- `update --force` to reinstall the current version.
- `cowork` sets up the Cowork tab: QEMU, OVMF firmware linked at the path the app expects, `vhost_vsock` at boot, and `kvm` group membership.
- `uninstall` removes the app and keeps your sign-in and chats.
- `version` prints the installed version.

### Changed
- Renamed from claude-desktop-fedora. The script is now `claude-desktop-rpm.sh`.

[Unreleased]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.6.0...HEAD
[1.6.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.5.1...v1.6.0
[1.5.1]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.4.1...v1.5.0
[1.4.1]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.3.1...v1.4.0
[1.3.1]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.1.3...v1.2.0
[1.1.3]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/ajithakdev/claude-desktop-rpm/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/ajithakdev/claude-desktop-rpm/releases/tag/v1.0.0
