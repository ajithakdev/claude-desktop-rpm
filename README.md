<div align="center">

<img src="docs/images/hero.svg" width="100%" alt="claude-desktop-rpm: Anthropic's official Claude Desktop on Fedora. Signature verified, no root, updates daily." />

<br />

<a href="https://fedoramagazine.org/installing-the-official-claude-desktop-linux-beta-on-fedora-linux/"><img src="docs/images/featured-fedora-magazine.svg" height="44" alt="Featured in Fedora Magazine" /></a>

[![CI](https://img.shields.io/github/actions/workflow/status/ajithakdev/claude-desktop-rpm/ci.yml?style=for-the-badge&label=tests&logo=githubactions&logoColor=white)](https://github.com/ajithakdev/claude-desktop-rpm/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/ajithakdev/claude-desktop-rpm?style=for-the-badge&color=D97757)](https://github.com/ajithakdev/claude-desktop-rpm/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/ajithakdev/claude-desktop-rpm/total?style=for-the-badge&label=downloads&color=3fb950)](https://github.com/ajithakdev/claude-desktop-rpm/releases)
[![Fedora 44 and 45](https://img.shields.io/badge/Fedora-44%20%7C%2045-51A2DA?style=for-the-badge&logo=fedora&logoColor=white)](https://fedoraproject.org)
[![Follow @ajithakdev](https://img.shields.io/github/followers/ajithakdev?style=for-the-badge&label=follow%20%40ajithakdev&logo=github&color=24292f)](https://github.com/ajithakdev)

**[Install](#install)** · **[Features](#features)** · **[Commands](#commands)** · **[What it changes](#what-it-changes-on-your-system)** · **[How it works](#how-it-works)** · **[FAQ](#faq)** · **[Guide](RESOURCES-AND-GUIDE.md)**

</div>

<br />

Anthropic publishes Claude Desktop for Linux as a `.deb` in its own APT repository. Fedora can't install that directly, so this script does what APT would: it fetches the signed repository index from `downloads.claude.ai`, verifies it against Anthropic's pinned key, checks the package checksum, and unpacks the package into `~/.local`. It needs no root, adds no third-party repository and doesn't repackage anything. It then adds the small pieces that Fedora needs and the `.deb` doesn't ship: a launcher, desktop integration, a daily update timer and a one-command Cowork setup.

> [!NOTE]
> Claude Desktop is Anthropic's proprietary app. Chat works on every plan, including Free; Claude Code and Cowork need a paid plan (Pro, Max, Ultra, Team or Enterprise). Details are in Anthropic's [download FAQ](https://claude.com/download) and [plan table](https://support.claude.com/en/articles/10065433-install-claude-desktop). This script is MIT licensed, isn't made by Anthropic, and doesn't redistribute any of its files.

<img src="docs/images/terminal.svg" width="100%" alt="Two terminals on Fedora: claude-desktop-rpm installs Claude Desktop 5.11492.2 into ~/.local and turns on daily updates; doctor reports every check ok and All good." />

## Install

```bash
sudo dnf install curl gnupg2 binutils tar
curl -fLO \
  https://github.com/ajithakdev/claude-desktop-rpm/releases/latest/download/claude-desktop-rpm.sh
chmod +x claude-desktop-rpm.sh && ./claude-desktop-rpm.sh install
```

On openSUSE Tumbleweed, use this in place of the `dnf` line:

```bash
sudo zypper install curl gpg2 gawk binutils tar
```

Run it as your normal user; it refuses to run as root. Open **Claude** from the app menu and sign in. The script copies itself to `~/.local/bin/claude-desktop-rpm`, so every later command works from any folder.

Two optional steps ask for sudo once each. `claude-desktop-rpm cowork` sets up the Cowork tab; log out and back in after it. `claude-desktop-rpm links` keeps sign-in working when your browser is Chromium, Chrome, Brave or Edge. If something looks off, run `claude-desktop-rpm doctor`; every warning comes with its fix.

Tested on Fedora 44 and 45 Workstation (GNOME, x86_64), and from install to uninstall in fresh Fedora 44 and 45 containers. Reported working on KDE Plasma and Fedora Atomic ([#2](https://github.com/ajithakdev/claude-desktop-rpm/issues/2)), on Cinnamon, where you may need to log out or reboot once before the menu entry and tray icon appear, and on COSMIC with `gnome-keyring` installed ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)). Tested on openSUSE Tumbleweed (KDE Plasma, x86_64) in a VM, Cowork included ([#17](https://github.com/ajithakdev/claude-desktop-rpm/issues/17), [#31](https://github.com/ajithakdev/claude-desktop-rpm/pull/31)); Leap 16.0 is tested only in a container (install, `update` and uninstall, no desktop). On aarch64 the script fetches Anthropic's arm64 package, and `cowork` isn't supported yet ([#4](https://github.com/ajithakdev/claude-desktop-rpm/issues/4)); test reports are welcome.

<details>
<summary><b>Screenshot</b> (Fedora 44 GNOME, dark mode)</summary>

<p align="center"><img src="docs/images/claude-desktop-fedora-dark.png" width="820" alt="Claude Desktop running on Fedora 44 GNOME in dark mode" /></p>

</details>

## Features

<table>
  <tr>
    <td width="50%" valign="top"><img src="docs/images/icons/shield.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Verified before it's unpacked</b><br /><sub>Pinned key fingerprint, a good signature from that key, an unexpired index, and SHA256 of the package list and the <code>.deb</code>. Any mismatch stops the install.</sub></td>
    <td width="50%" valign="top"><img src="docs/images/icons/home.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>No root to install</b><br /><sub>Everything lives under <code>~/.local</code> and <code>~/.config</code>. <code>uninstall</code> removes it and keeps your chats and sign-in.</sub></td>
  </tr>
  <tr>
    <td valign="top"><img src="docs/images/icons/wrench.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Fixes in the launcher, not the app</b><br /><sub>Dark mode, the tray icon, GNOME search and the app menu. Anthropic's files stay exactly as shipped.</sub></td>
    <td valign="top"><img src="docs/images/icons/refresh.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Daily updates</b><br /><sub>A systemd user timer runs the same verified install. If Claude is open, the update is staged and applied on the next launch.</sub></td>
  </tr>
  <tr>
    <td valign="top"><img src="docs/images/icons/vm.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Cowork in one command</b><br /><sub>Installs QEMU, OVMF and virtiofsd from Fedora's or openSUSE's repos, loads <code>vhost_vsock</code> at boot and adds you to the <code>kvm</code> group.</sub></td>
    <td valign="top"><img src="docs/images/icons/users.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Profiles</b><br /><sub><code>profile add work</code> adds a "Claude (work)" menu entry with its own sign-in and chats, open next to your default one.</sub></td>
  </tr>
  <tr>
    <td valign="top"><img src="docs/images/icons/pulse.svg" width="20" height="20" align="top" alt="" />&nbsp; <b><code>doctor</code></b><br /><sub>Checks the app, the desktop integration and every Cowork prerequisite, and prints the fix for each failure.</sub></td>
    <td valign="top"><img src="docs/images/icons/flask.svg" width="20" height="20" align="top" alt="" />&nbsp; <b>Tested on every pull request</b><br /><sub>ShellCheck, attacks against a tampered fake repository, a real install, and a fresh Fedora 44 container from install to uninstall.</sub></td>
  </tr>
</table>

## Commands

| Command | What it does |
| --- | --- |
| `install`, `update` | Install the newest version. Does nothing if you're current. |
| `update --force` | Reinstall the current version, or accept an older one. |
| `auto-update on`, `off` | Turn the daily update check on or off. No argument shows its state. |
| `doctor`, `doctor --report` | Check everything and print fixes. `--report` prints it all as one block to paste into a bug report. |
| `cowork` | Set up Cowork (uses sudo). |
| `links` | Put a small `xdg-open` in `/usr/local/bin` (uses sudo), so a browser Claude starts does not pose as Claude and sign-in completes. |
| `profile add NAME`, `remove NAME` | A second account, open side by side: adds "Claude (NAME)" to the app menu with its own sign-in and chats. `profile` alone lists them. |
| `self-update` | Replace the script with the latest release, after checking it against that release's `SHA256SUMS`. The daily timer updates the app, not the script. |
| `version` | Print this script's version and the installed Claude Desktop version. |
| `uninstall` | Remove everything it added. Chats and sign-in stay. |

In Bash, Tab completes the commands, their options and your profile names. It needs Fedora's `bash-completion` package, and works in terminals you open after installing.

## What it changes on your system

| Area | What happens |
| :---: | --- |
| <img src="docs/images/icons/folder.svg" width="20" height="20" alt="" /><br />Files | Only `~/.local` and `~/.config`; every path is in the [guide](RESOURCES-AND-GUIDE.md#files-it-writes). `uninstall` removes them and rebuilds the menu, file-type and icon caches. Your chats and sign-in in `~/.config/Claude` stay. |
| <img src="docs/images/icons/globe.svg" width="20" height="20" alt="" /><br />Network | The script only talks to `downloads.claude.ai`, plus this repo's GitHub releases when you run `self-update`. Redirects away from HTTPS are refused. The app itself talks to Anthropic's servers, as on every platform. |
| <img src="docs/images/icons/key.svg" width="20" height="20" alt="" /><br />Root | `install`, `update` and `uninstall` never use sudo. `cowork` does, to install `qemu-system-x86-core`, `edk2-ovmf` and `virtiofsd` from Fedora's repos, write `/etc/modules-load.d/vhost_vsock.conf`, load `vhost_vsock` and add you to the `kvm` group. On openSUSE it installs `qemu-x86`, `qemu-ovmf-x86_64` and `virtiofsd` instead, and links the firmware into `/usr/share/OVMF`, where the app looks for it (openSUSE's firmware package doesn't use that folder); `uninstall` prints the command that removes those links. `links` does, to write one file, `/usr/local/bin/xdg-open`, so a browser that Claude opens doesn't pose as Claude. Neither changes a file a package owns, so `rpm -V` stays clean. |
| <img src="docs/images/icons/refresh.svg" width="20" height="20" alt="" /><br />Updates | A systemd user timer (`claude-desktop-rpm-update.timer`) checks once a day. If Claude is open, the verified update waits and goes in the next time you start it. `auto-update off` stops it. |
| <img src="docs/images/icons/users.svg" width="20" height="20" alt="" /><br />Profiles | `profile add work` adds a "Claude (work)" menu entry. The launcher passes Chromium's `--user-data-dir`, so its data lives in `~/.config/Claude-work` and the app files stay untouched. Anthropic doesn't officially support other data folders, so a future version could ignore the flag; your default profile is never affected. Each open profile has its own tray icon. The icons look alike, and the tray menu shows each account's plan. |
| <img src="docs/images/icons/flask.svg" width="20" height="20" alt="" /><br />Tested | `tests/sandbox.sh` checks all of this in a fresh Fedora 44 container on every pull request. |

## How it works

```mermaid
flowchart LR
    A["Anthropic's repo<br/>downloads.claude.ai"] --> B{"Key, signature<br/>and checksums ok?"}
    B -- no --> X["Stop"]
    B -- yes --> D["Unpack into<br/>~/.local"]
    D --> E["Launcher with<br/>Fedora fixes"]
    E -. daily timer .-> A
```

1. Download Anthropic's signing key and repository metadata from `downloads.claude.ai`. Use `InRelease` if present, or `Release` plus `Release.gpg` if `InRelease` returns HTTP 404 or its signature doesn't verify. If that pair doesn't match, the script fetches it again, up to 3 times.
2. Check the key's fingerprint against the one pinned in the script, verify the metadata signature with that key, and check the signed `Valid-Until` date.
3. Download the package list, compare its SHA256 with the index, and read the newest version from it. The package path must look like Anthropic's, and a version older than the installed one is refused unless you pass `--force`.
4. Download the `.deb` and compare its SHA256 with the package list.
5. Unpack it with `ar` and `tar` into a new folder, then swap it in place of the old one. Write the launcher, desktop entry, icons and GNOME search provider.
6. The daily timer runs steps 1 to 5 again.

Any failed check stops the run before anything is installed. [SECURITY.md](SECURITY.md) covers the threat model, and `tests/mock-repo.sh` has a tampered-repository case for every check.

## Why this one

| | claude-desktop-rpm | Third-party dnf repos | Build-your-own RPM scripts |
| --- | --- | --- | --- |
| Who you trust | Anthropic only | Anthropic and the repo owner's key | Anthropic and the build script |
| App files | Unmodified | Some patch the app | Unmodified or patched |
| Needs root to install | No | Yes | Yes |
| Updates | Daily, automatic | With `dnf upgrade` | Re-run the build |

Pick this one if you want Anthropic's exact build with no extra signing key on your system. Other good options: [claude-desktop-debian](https://github.com/aaddrick/claude-desktop-debian) (APT and DNF repos), [claude-desktop-fedora](https://github.com/dewzor/claude-desktop-fedora) (native RPM with Copr updates) and [claude-desktop-linux-flake](https://github.com/k3d3/claude-desktop-linux-flake) (Nix).

## FAQ

<details>
<summary><b>Is this official?</b></summary>
<br />
No. The app is Anthropic's official Linux build; the installer is a community project, not affiliated with Anthropic. Anthropic <a href="https://code.claude.com/docs/en/desktop-linux">supports only Debian-based distributions today</a>.
</details>

<details>
<summary><b>Why isn't it an <code>.rpm</code> file?</b></summary>
<br />
An RPM would need root to install and a signing key you'd have to trust. Unpacking Anthropic's package into your home folder avoids both. The name says what it's for: RPM-based systems.
</details>

<details>
<summary><b>What doesn't work?</b></summary>
<br />
Computer Use, which Anthropic's Linux build doesn't have yet on any distribution. Dictation works (tested in 3.6556.2, chat and Code tabs). RHEL, Rocky and Alma probably work, and reports are welcome.
</details>

<details>
<summary><b>What if something looks wrong?</b></summary>
<br />
Run <code>claude-desktop-rpm doctor</code>. The <a href="RESOURCES-AND-GUIDE.md#when-something-goes-wrong">guide</a> covers the rest, such as the app's "Update available" button, a light System theme, or "Hardware acceleration disabled" after a reboot.
</details>

## Contributing

Bug reports, test reports from other desktops and fixes are welcome. [CONTRIBUTING](.github/CONTRIBUTING.md) has the setup and the four test scripts, and there are [good first issues](https://github.com/ajithakdev/claude-desktop-rpm/labels/good%20first%20issue): test it on XFCE, Hyprland, niri or LXQt ([#15](https://github.com/ajithakdev/claude-desktop-rpm/issues/15)), or let people stay on one Claude Desktop version ([#21](https://github.com/ajithakdev/claude-desktop-rpm/issues/21)). Questions go to [Discussions](https://github.com/ajithakdev/claude-desktop-rpm/discussions).

## Releases and downloads

<p>
<a href="https://github.com/ajithakdev/claude-desktop-rpm/releases/latest"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/release-dark.svg" /><img alt="Latest release: version, date, the newest Claude Desktop in Anthropic's repository, desktops it was tested on and the checks it runs" src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/release-light.svg" width="49%" align="top" /></picture></a>
<a href="https://github.com/ajithakdev/claude-desktop-rpm/releases"><picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/stats-dark.svg" /><img alt="Stars over time and script downloads per release" src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/stats-light.svg" width="49%" align="top" /></picture></a>
</p>

The card counts downloads of the script itself, which is close to the number of installs, since app updates come from Anthropic and not from this script. The Downloads badge at the top also counts `SHA256SUMS`, so it reads higher. Both cards redraw four times a day.

## Credits

Maintained by [ajithakdev](https://github.com/ajithakdev). Written with help from Claude, Anthropic's AI assistant, which drafted much of the script, tests and docs; every change is reviewed and tested before release.

These people found bugs, tested on other desktops or reviewed the project, and it is better for it. Fedora names link to their [Fedora Discussion](https://discussion.fedoraproject.org) profiles, where the [article review](https://discussion.fedoraproject.org/t/205949) and the [script thread](https://discussion.fedoraproject.org/t/205947) happened.

**Testing on other desktops and distributions**

<table>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://github.com/aurora"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-aurora.svg" width="72" height="72" alt="Harald Lapp" /></a><br /><a href="https://github.com/aurora"><sub><b>Harald Lapp</b></sub></a><br /><sub>KDE Plasma test <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/2">#2</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/edouard-lopez"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-edouard-lopez.svg" width="72" height="72" alt="Édouard Lopez" /></a><br /><a href="https://github.com/edouard-lopez"><sub><b>Édouard Lopez</b></sub></a><br /><sub>Cinnamon test <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/15">#15</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/whud"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-whud.svg" width="72" height="72" alt="whud" /></a><br /><a href="https://github.com/whud"><sub><b>whud</b></sub></a><br /><sub>openSUSE support <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/31">#31</a>, script version <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/65">#65</a></sub></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://github.com/ch3rrix"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-ch3rrix.svg" width="72" height="72" alt="ch3rrix" /></a><br /><a href="https://github.com/ch3rrix"><sub><b>ch3rrix</b></sub></a><br /><sub>Fedora 45 test <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/36">#36</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/michaaels"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-michaaels.svg" width="72" height="72" alt="Michael" /></a><br /><a href="https://github.com/michaaels"><sub><b>Michael</b></sub></a><br /><sub>Update test <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/36">#36</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/smashton818"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-smashton818.svg" width="72" height="72" alt="smashton818" /></a><br /><a href="https://github.com/smashton818"><sub><b>smashton818</b></sub></a><br /><sub>KDE and COSMIC tests <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/15">#15</a></sub></td>
  </tr>
</table>

**Bug reports, fixes and security**

<table>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://discussion.fedoraproject.org/u/thephatlee"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-thephatlee.svg" width="72" height="72" alt="Marko Jokinen" /></a><br /><a href="https://discussion.fedoraproject.org/u/thephatlee"><sub><b>Marko Jokinen</b></sub></a><br /><sub>Signature check <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/7">#7</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/martinmilani"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-martinmilani.svg" width="72" height="72" alt="Martin Milani" /></a><br /><a href="https://github.com/martinmilani"><sub><b>Martin Milani</b></sub></a><br /><sub>InRelease 404 report <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/35">#35</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/suiahae"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-suiahae.svg" width="72" height="72" alt="suiahae" /></a><br /><a href="https://github.com/suiahae"><sub><b>suiahae</b></sub></a><br /><sub>Release.gpg fix <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/36">#36</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/dmaglio"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-dmaglio.svg" width="72" height="72" alt="dmaglio" /></a><br /><a href="https://github.com/dmaglio"><sub><b>dmaglio</b></sub></a><br /><sub>BAD InRelease report <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/49">#49</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/agusprayogi02"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-agusprayogi02.svg" width="72" height="72" alt="Agus Prayogi" /></a><br /><a href="https://github.com/agusprayogi02"><sub><b>Agus Prayogi</b></sub></a><br /><sub>BAD InRelease fix <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/48">#48</a></sub></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://github.com/csp-andreasglashauser"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-csp-andreasglashauser.svg" width="72" height="72" alt="Andreas Glashauser" /></a><br /><a href="https://github.com/csp-andreasglashauser"><sub><b>Andreas Glashauser</b></sub></a><br /><sub>Keyring fix for sway <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/46">#46</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/NginxL"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-NginxL.svg" width="72" height="72" alt="NginxL" /></a><br /><a href="https://github.com/NginxL"><sub><b>NginxL</b></sub></a><br /><sub>openSUSE gawk fix <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/42">#42</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/jh-cmd-project"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-jh-cmd-project.svg" width="72" height="72" alt="jh-cmd-project" /></a><br /><a href="https://github.com/jh-cmd-project"><sub><b>jh-cmd-project</b></sub></a><br /><sub>Proxy and firewall guide <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/56">#56</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/MchMichael"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-MchMichael.svg" width="72" height="72" alt="MchMichael" /></a><br /><a href="https://github.com/MchMichael"><sub><b>MchMichael</b></sub></a><br /><sub>KWallet report <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/47">#47</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/eydamson-dev"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-eydamson-dev.svg" width="72" height="72" alt="Adamson Vispo" /></a><br /><a href="https://github.com/eydamson-dev"><sub><b>Adamson Vispo</b></sub></a><br /><sub>Link loop fix <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/66">#66</a></sub></td>
  </tr>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://github.com/jeremyjpj0916"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-jeremyjpj0916.svg" width="72" height="72" alt="jeremyjpj0916" /></a><br /><a href="https://github.com/jeremyjpj0916"><sub><b>jeremyjpj0916</b></sub></a><br /><sub>Cowork message on ARM <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/64">#64</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://github.com/Kartikey22196"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-Kartikey22196.svg" width="72" height="72" alt="KTK" /></a><br /><a href="https://github.com/Kartikey22196"><sub><b>KTK</b></sub></a><br /><sub>Tab completion <a href="https://github.com/ajithakdev/claude-desktop-rpm/pull/63">#63</a></sub></td>
  </tr>
</table>

**Fedora Magazine review**

<table>
  <tr>
    <td align="center" valign="top" width="150"><a href="https://discussion.fedoraproject.org/u/glb"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-glb.svg" width="72" height="72" alt="Gregory Lee Bartholomew" /></a><br /><a href="https://discussion.fedoraproject.org/u/glb"><sub><b>Gregory Lee Bartholomew</b></sub></a><br /><sub>Magazine review <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/8">#8</a> <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/9">#9</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://discussion.fedoraproject.org/u/rlengland"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-rlengland.svg" width="72" height="72" alt="Richard England" /></a><br /><a href="https://discussion.fedoraproject.org/u/rlengland"><sub><b>Richard England</b></sub></a><br /><sub>Magazine review <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/8">#8</a> <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/9">#9</a></sub></td>
    <td align="center" valign="top" width="150"><a href="https://discussion.fedoraproject.org/u/jflory7"><img src="https://raw.githubusercontent.com/ajithakdev/claude-desktop-rpm/stats/avatar-jflory7.svg" width="72" height="72" alt="Justin Wheeler" /></a><br /><a href="https://discussion.fedoraproject.org/u/jflory7"><sub><b>Justin Wheeler</b></sub></a><br /><sub>Magazine review <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/8">#8</a> <a href="https://github.com/ajithakdev/claude-desktop-rpm/issues/9">#9</a></sub></td>
  </tr>
</table>

For [#35](https://github.com/ajithakdev/claude-desktop-rpm/issues/35), thanks also to [suwardhana](https://github.com/suwardhana) for reviewing the fix, [agusprayogi02](https://github.com/agusprayogi02) for a second fix in [#37](https://github.com/ajithakdev/claude-desktop-rpm/pull/37), and [eslam793](https://github.com/eslam793), [starquake](https://github.com/starquake), [zwakrim1190](https://github.com/zwakrim1190), [danmilon](https://github.com/danmilon), [qiou](https://github.com/qiou), [tanguy-c](https://github.com/tanguy-c) and [INeDiA](https://github.com/INeDiA) for confirming the bug and the fix.

For [#49](https://github.com/ajithakdev/claude-desktop-rpm/issues/49), thanks also to [walkafwalka](https://github.com/walkafwalka) for a second fix in [#51](https://github.com/ajithakdev/claude-desktop-rpm/pull/51), and [krishna-creatium](https://github.com/krishna-creatium) and [oomoto1124](https://github.com/oomoto1124) for confirming the bug.

Thanks also to the free services this project runs on: [GitHub](https://github.com) for hosting, CI and releases, [Shields.io](https://shields.io) for the badges, and [Fedora Discussion](https://discussion.fedoraproject.org) for the place to ask.

## More from me

<details>
<summary>Other things I build</summary>

| Project | What it is |
| --- | --- |
| [Toolglass](https://toolglass.ajithakdev.com) ([repo](https://github.com/ajithakdev/toolglass)) | 41 free tools that run in your browser: image compressor, screen recorder, JSON, JWT, regex and more. Works offline, no tracking. |
| [MeterX](https://meterx.ajithakdev.com) ([repo](https://github.com/ajithakdev/meterx)) | A speed test in your browser toolbar: download, upload, ping, jitter and packet loss. |
| [Minnoli](https://minnoli.ajithakdev.com) | All the Tamil Nadu electricity bills you look after on one screen, sorted by due date, in Tamil and English. |
| [amazon-pincode-checker](https://github.com/ajithakdev/amazon-pincode-checker) | Checks whether an Amazon.in product delivers to a list of Indian pincodes. |
| [clip-paste](https://github.com/ajithakdev/clip-paste) | A clipboard manager for the COSMIC desktop that pastes straight into your window. |
| [CNoBS](https://github.com/ajithakdev/CNoBS) | Learn C in 20-minute chunks: see the output, guess, then break it. |

More at [ajithakdev.com](https://ajithakdev.com).

</details>

## Support

The script is free and stays free. If it saved you an evening, a star, a follow on [GitHub](https://github.com/ajithakdev) or a test report from your desktop helps a lot. If you'd like to send a small thank-you:

<table>
  <tr>
    <td align="center" valign="top" width="280"><b>From anywhere</b><br /><br /><a href="https://ko-fi.com/ajithakdev"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi" /></a><br /><br /><sub>Card or PayPal on <a href="https://ko-fi.com/ajithakdev">ko-fi.com/ajithakdev</a></sub></td>
    <td align="center" valign="top" width="280"><b>In India, over UPI</b><br /><br /><img src="docs/images/upi-qr.svg" width="120" height="120" alt="UPI QR code for ajithakdev@sbi" /><br /><code>ajithakdev@sbi</code><br /><sub>Scan or paste into GPay, PhonePe or any UPI app</sub></td>
  </tr>
</table>

## License

MIT for the script. Claude Desktop is Anthropic's software under [Anthropic's terms](https://www.anthropic.com/legal/consumer-terms). Not affiliated with or endorsed by Anthropic.
