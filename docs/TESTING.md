# Testing checklist

Run the automated test first, then the manual checks that need a real desktop. Tick every box before tagging a release.

## Automated

```bash
shellcheck claude-desktop-rpm.sh tests/*.sh
tests/mock-repo.sh
tests/e2e.sh
tests/guidelines.sh
tests/sandbox.sh   # needs podman; SKIP_COWORK=1 skips the QEMU download
```

`tests/guidelines.sh` reads the repo and checks it against Fedora's rules: the [Fedora Magazine writing guidelines](https://docs.fedoraproject.org/en-US/fedora-magazine/writing-guidelines/), the [AI-Assisted Contributions Policy](https://docs.fedoraproject.org/en-US/council/policy/ai-contribution-policy/) and what the Magazine editors asked for in the [article proposal](https://discussion.fedoraproject.org/t/205949). It checks that:

- [ ] no `sudo` command writes under `/usr` except `links` writing `/usr/local/bin/xdg-open` and `cowork` linking the firmware into `/usr/share/OVMF` (openSUSE branch only, each `ln` line named exactly, and pointing only at openSUSE's own firmware); a `sudo` anywhere on a line counts, not only at its start, there are no third-party repos (Copr included), no `rpm -i` from a URL and no `curl | sh`
- [ ] every `sudo dnf` call installs or reinstalls Fedora packages and every `sudo zypper` call installs openSUSE packages, by package name only (no options), and only `cowork` and `links` run sudo
- [ ] the script refuses root and only contacts `downloads.claude.ai`, plus this repo's latest release for `self-update`
- [ ] the license is MIT with an SPDX header; the README says Claude Desktop is proprietary, which plan each feature needs, links Anthropic's terms, says it isn't affiliated and discloses AI help
- [ ] the docs have no em or en dashes, no exclusionary terms, US spelling, third-party names styled as their owners do, and sentence-case headings
- [ ] every relative link and README anchor resolves, CHANGELOG has an Unreleased section, the script's `VERSION` is the newest released version in CHANGELOG, and the README covers every command and needed package (on both the `dnf` and `zypper` lines)

`tests/sandbox.sh` starts a fresh Fedora 44 container and works as a normal user with no sudo rights. It checks that:

- [ ] the README's `dnf` line is enough to install, and install needs no sudo
- [ ] `version` and `doctor` run
- [ ] every file written is in a location RESOURCES-AND-GUIDE.md lists
- [ ] `uninstall` leaves only the regenerated desktop caches, and none of them still mention Claude
- [ ] `cowork` installs only packages from Fedora's repos, leaves `rpm -V edk2-ovmf` clean, writes the `vhost_vsock` file and adds the `kvm` group
- [ ] `cowork` restores `edk2-ovmf`'s links when an older release replaced them
- [ ] `links` refuses without `xdg-utils` and writes nothing, then writes one root-owned `/usr/local/bin/xdg-open` that no package owns, runs again cleanly, and leaves an `xdg-open` or a symlink it did not write alone

`tests/mock-repo.sh` serves a fake repository on 127.0.0.1 and runs full installs into temporary folders. It checks that clean repositories install with either `InRelease` or `Release` plus `Release.gpg`. Both formats refuse a signature from a second key in `key.asc`, a bad signature, an expired index, a missing `Valid-Until`, a tampered `Packages`, a tampered `.deb`, an odd package path, and an older version. It also checks that a missing pinned key is refused, a missing `Release` or `Release.gpg` stops the fallback, a bad `InRelease` signature falls back only to a `Release.gpg` that passes every check, and an HTTP 500 does not trigger the fallback. A `Release` and `Release.gpg` pair from two different uploads installs if it matches within three tries and is refused after that. `self-update` installs a script matching its `SHA256SUMS` but refuses a wrong checksum or a checksum line for another file.

`tests/e2e.sh` downloads the real package from Anthropic and installs it into a temporary folder, so it never touches `~/.local`. It checks:

- [ ] the signing key, live repository metadata signature (inline or detached) and both checksums pass (any failure stops the install)
- [ ] a test `InRelease` signed by a second key in `key.asc`, or by an expired pinned key, is refused; unsigned text after the inline signature is dropped
- [ ] `update` refuses to install an older version
- [ ] `self-update` installs the latest release's script, it matches the published `SHA256SUMS`, and a second run changes nothing
- [ ] the app, version file, launcher, menu entry, `claude://` handler, icons, search provider and the script's own copy are in place
- [ ] `update` does nothing when the version is current
- [ ] `version` prints the script's own version, then the installed Claude Desktop version
- [ ] Tab completion offers every command in the usage line, `--force` after `update`, `on` and `off` after `auto-update`, `--report` after `doctor`, `add`, `remove` and `list` after `profile`, and your profiles after `profile remove`; it never runs anything in a file name; file names still complete; `update` adds the completion file to an install that has none, and goes on when it cannot write it
- [ ] the launcher sets `GTK_THEME=Adwaita:dark` when GNOME's style is dark, leaves it unset when light, and keeps a `GTK_THEME` you set yourself
- [ ] the launcher adds `--disable-features=GlobalShortcutsPortal` on GNOME only
- [ ] the launcher adds `--password-store=gnome-libsecret` everywhere but KDE (`XDG_CURRENT_DESKTOP`, or `KDE_FULL_SESSION` when that is empty), also when neither is set, and never next to a `--password-store` you pass
- [ ] the launcher puts its `xdg-open` first on Claude's PATH, and that `xdg-open` drops `CHROME_DESKTOP` for Claude only and opens the link once, wherever its folder is on PATH
- [ ] the `/usr/local/bin/xdg-open` that `links` writes drops `CHROME_DESKTOP` for Claude and its profiles, keeps any other value, and `links` runs sudo only to install that one file
- [ ] with Claude open, `update` refuses, `update --auto` stages the new version without touching the app, and does not download it twice
- [ ] `apply-staged` waits while Claude is open, then installs the staged version and clears the stage
- [ ] `doctor` runs, lists the GNOME search provider only on GNOME, and on COSMIC Wayland points Quick Entry at the tray icon instead of a GNOME or KDE portal; with a fake `busctl` first on PATH, on KDE (or with only `KDE_FULL_SESSION` set) it is ok when `org.kde.kwalletd6` is listed (running or activatable) and warns with the `--password-store=basic` hint when no KWallet is listed, and off KDE it keeps the Secret Service check
- [ ] a Tumbleweed or Leap `os-release` picks zypper, anything else `dnf`; `cowork` links only where nothing is, or relinks its own links (even dangling ones), and leaves someone else's link (dangling or not), a real file or a folder alone; the two links are judged together, so with CODE ours and VARS missing or someone else's, `doctor` warns and there's no uninstall hint; `cowork` stops before sudo if `/usr/share/OVMF` isn't a plain folder (a file or any link); with sudo replaced by a recorder, `cowork` runs to the end on each, writes no links when both are already ours or someone else's, and stops before linking when the firmware is missing (the dry runs skip without `/dev/kvm`)
- [ ] on aarch64 (a fake `uname`), `cowork` stops before sudo with one line that points to issue #4, and `doctor` and `doctor --report` say the same instead of the KVM, QEMU and firmware checks
- [ ] `doctor --report` is one `<details>` block with the system, the script's version and checksum, and the checks, never prints the home path, and its log part keeps only errors, warnings and sign-in steps with repeats collapsed; `redact` scrubs home paths, emails, UUIDs, tokens and URL queries
- [ ] `profile add` writes a menu entry whose every `Exec` passes `--profile`, without the `claude://` handler; `profile list` shows it; bad names and removing a missing profile fail
- [ ] the launcher gives `--profile NAME` its own `--user-data-dir`, rejects bad names, sends `claude://` links to the profile opened last only while it is open, and back to default after a plain launch; `profile remove` refuses while the profile is open
- [ ] `uninstall` removes the app, launcher, script copy, menu entry, `xdg-open` shim, profile entries, the last-profile file, the Tab completion file and search provider, and prints how to remove the openSUSE firmware links (checked only where those links exist)

CI runs the same script on every push and every Monday.

## Manual (on Fedora with a desktop)

- [ ] `./claude-desktop-rpm.sh install` finishes, and Claude shows up in the app menu
- [ ] Sign-in in the browser comes back to the app (tests the `claude://` handler)
- [ ] On GNOME, starting Claude (and a second profile) shows no "Add Keyboard Shortcuts" prompt
- [ ] After `links`, with the browser fully closed, sign in to Claude Code (or Claude) again: the browser gets its own dock icon and the sign-in returns to the app on its own. Without `links`, newer app builds skip the launcher's shim, and the browser takes Claude's identity and never hands `claude://` back
- [ ] With the browser fully closed, open a link from Claude (for example the update notice). The browser gets its own dock icon, not Claude's, and Settings > Apps > Default Apps still shows your browser. Test it cold: a browser that is already open keeps its own environment, which is how this bug got past us (`CHROME_DESKTOP` leaked from Claude into the browser it started)
- [ ] Settings > Appearance > System: dark when GNOME's style is Dark, light when Light (quit and reopen Claude after switching)
- [ ] Light and Dark buttons still work
- [ ] `claude-desktop-rpm doctor` shows no warnings you didn't expect, and `doctor --report` shows nothing you wouldn't post
- [ ] `systemctl --user list-timers claude-desktop-rpm-update.timer` shows the next run; `auto-update off` removes it and `auto-update on` brings it back
- [ ] Run `systemctl --user start claude-desktop-rpm-update.service` with an older version installed and Claude open: a notification says the update is ready, and reopening Claude starts the new version
- [ ] GNOME Activities search for a Claude session title shows it, and clicking it opens the session
- [ ] Quit Claude, run `update`: says up to date, or installs the new version
- [ ] `update` while Claude is running stops with "quit it first"
- [ ] `cowork`, log out and in, then a Cowork task starts
- [ ] after `cowork`, `rpm -V edk2-ovmf` prints nothing and `doctor` shows no firmware warning
- [ ] `uninstall` removes the menu entry; `~/.config/Claude` is still there
- [ ] `profile add work`, open "Claude (work)", sign in with a second account: both windows stay open, each keeps its own chats after a restart, and a sign-in started from the browser lands in the right window
- [ ] with two profiles open, the Quick Entry hotkey still opens one of them and no error or repeated shortcut dialog appears
- [ ] after `uninstall`, a `.mcpb` file no longer opens with Claude

On openSUSE Tumbleweed (no CI; Leap is untested, only its package names were checked in a Leap 16.0 container):

- [ ] the README's zypper line is enough for `install`, and `doctor` is green
- [ ] `cowork`, log out and in: `doctor` shows no Cowork warnings, a Cowork task starts, and `rpm -V qemu-ovmf-x86_64` prints nothing
