#!/usr/bin/env bash
# End-to-end check: real download from Anthropic, install into a throwaway prefix,
# then update, launcher, version and uninstall. Never touches ~/.local.
# shellcheck disable=SC2016 # the bash -c snippets expand their own $1 and $2
set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/claude-desktop-rpm.sh"
export CLAUDE_DESKTOP_PREFIX
CLAUDE_DESKTOP_PREFIX=$(mktemp -d)
P=$CLAUDE_DESKTOP_PREFIX
export XDG_CONFIG_HOME=$P/.config # profiles and the last-profile file stay in the temp prefix
export XDG_CURRENT_DESKTOP=test # launcher flags for GNOME are checked on their own below
running=
trap 'if [ -n "$running" ]; then kill "$running" 2>/dev/null || true; fi; rm -rf "$P"' EXIT

pass=0
fail() { echo "FAIL: $*" >&2; exit 1; }
# check "what" command...: run the command, count a pass or stop.
check() { local what=$1; shift; if "$@"; then echo "  ok: $what"; pass=$((pass + 1)); else fail "$what"; fi; }

echo "== install"
"$SCRIPT" install
check "app binary" test -x "$P/lib/claude-desktop/claude-desktop"
v=$(cat "$P/lib/claude-desktop/.deb-version")
check "version file ($v)" test -n "$v"
check "launcher" test -x "$P/bin/claude-desktop"
check "menu entry points at launcher" grep -q "^Exec=$P/bin/claude-desktop" "$P/share/applications/com.anthropic.Claude.desktop"
check "claude:// handler" grep -q 'x-scheme-handler/claude' "$P/share/applications/com.anthropic.Claude.desktop"
check "icons" test -f "$P/share/icons/hicolor/256x256/apps/claude-desktop.png"
check "script copied to bin" test -x "$P/bin/claude-desktop-rpm"
check "search provider ini" test -f "$P/share/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini"
check "search provider runs from the install" grep -q "gjs -m $P/lib/claude-desktop/resources/gnome-search-provider/searchProvider.js" \
  "$P/share/dbus-1/services/com.anthropic.Claude.SearchProvider.service"

echo "== tab completion"
# complete_words word...: what Tab offers for these words; the last one is being typed.
complete_words() {
  PATH="$P/bin:$PATH" bash -c 'source "$1"; shift; COMP_WORDS=("$@"); COMP_CWORD=$(($# - 1)); _claude_desktop_rpm; echo "${COMPREPLY[*]}"' \
    _ "$P/share/bash-completion/completions/claude-desktop-rpm" claude-desktop-rpm "$@"
}
offers() { local want=$1 got; shift; got=$(complete_words "$@"); check "Tab after '$*' offers '$want' (got '$got')" test "$got" = "$want"; }
usage=$("$SCRIPT" 2>/dev/null || true); usage=${usage#*\{}; usage=$(sed 's/ *\[[^]]*\]//g; s/[|}]/ /g' <<< "$usage")
check "Tab offers every command in the usage line" \
  test "$(complete_words '' | tr ' ' '\n' | sort)" = "$(xargs -n1 <<< "$usage" | sort)"
offers "update uninstall" u
offers "on off" auto-update ''
offers "add remove list" profile ''
offers "remove" profile r
offers "--force" update ''
offers "--report" doctor ''
offers "" version ''
offers "" profile add ''
check "Tab works with the cursor before other words and with another IFS" test "on off" = "$(bash -c '
  source "$1"; IFS=:; COMP_WORDS=(claude-desktop-rpm auto-update "" extra); COMP_CWORD=2; _claude_desktop_rpm; IFS=" "; echo "${COMPREPLY[*]}"' \
  _ "$P/share/bash-completion/completions/claude-desktop-rpm")"
check "file names still complete, as in 'doctor --report > file'" bash -c 'source "$1"; [[ $(complete -p claude-desktop-rpm) == *"-o default"* ]]' _ "$P/share/bash-completion/completions/claude-desktop-rpm"

echo "== signature must come from the pinned key"
# key.asc with Anthropic's key plus a second key that signs a fake index.
g=$P/.sigtest; mkdir -p "$g"
curl -fsSL --retry 3 https://downloads.claude.ai/claude-desktop/key.asc -o "$g/key.asc"
mkdir -m 700 "$g/gpg"; export GNUPGHOME=$g/gpg
gpg -q --import "$g/key.asc" 2>/dev/null
check "live signed metadata accepted" bash -c 'source "$1"; fetch_release "$2"' _ "$SCRIPT" "$g"
gpg -q --batch --passphrase '' --quick-gen-key attacker@example.invalid ed25519 sign never 2>/dev/null
atk=$(gpg --with-colons -k attacker@example.invalid 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
printf 'Origin: fake\n' | gpg -q --batch -u "$atk" --clearsign > "$g/Fake" 2>/dev/null
# A pinned key that expired: made and used 10 days ago, valid for 1 day.
old=$(date -d '-10 days' +%Y%m%dT%H%M%S)
gpg -q --batch --passphrase '' --faked-system-time "$old" --quick-gen-key expired@example.invalid ed25519 sign 1d 2>/dev/null
exp=$(gpg --with-colons -k expired@example.invalid 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
printf 'Origin: old\n' | gpg -q --batch --faked-system-time "$old" -u "$exp" --clearsign > "$g/Old" 2>/dev/null
{ cat "$g/Fake"; printf 'SHA256:\n deadbeef 1 main/binary-amd64/Packages\n'; } > "$g/Appended"
# verify file [pin]: check an inline signature, optionally with another pinned key.
verify() { bash -c 'source "$1"; KEY_FPR=${3:-$KEY_FPR}; verify_inrelease "$2" "$2.out"' _ "$SCRIPT" "$@"; }
rejects() { local err; err=$(verify "$@" 2>&1) && return 1; grep -q "not signed by Anthropic's key" <<< "$err"; }
check "fake index is really signed by the second key" verify "$g/Fake" "$atk"
check "index signed by the second key rejected" rejects "$g/Fake"
check "expired pinned key rejected" rejects "$g/Old" "$exp"
dropped() { verify "$g/Appended" "$atk" && ! grep -q deadbeef "$g/Appended.out"; }
check "unsigned text after the signature is dropped" dropped
gpgconf --kill gpg-agent 2>/dev/null || true; unset GNUPGHOME

echo "== update when current"
check "no re-download when current" grep -q "already up to date" <<< "$("$SCRIPT" update)"
rm "$P/share/bash-completion/completions/claude-desktop-rpm" # an install from before tab completion
chmod 555 "$P/share/bash-completion/completions"
got=$("$P/bin/claude-desktop-rpm" update 2>/dev/null) || got="exit $?"
check "update goes on when it cannot write the completion file" grep -q "already up to date" <<< "$got"
chmod 755 "$P/share/bash-completion/completions"
"$P/bin/claude-desktop-rpm" update >/dev/null
check "update adds the completion file to an older install" test -f "$P/share/bash-completion/completions/claude-desktop-rpm"
own=$(sed -n 's/^VERSION=//p' "$SCRIPT")
check "version prints the script's version, then the app's" \
  test "$("$SCRIPT" version)" = "claude-desktop-rpm $own"$'\n'"installed: $v"
echo 999.0.0 > "$P/lib/claude-desktop/.deb-version"
check "refuses to downgrade" grep -q "older than the installed 999.0.0" <<< "$("$SCRIPT" update 2>&1 || true)"
echo "$v" > "$P/lib/claude-desktop/.deb-version"

echo "== launcher picks the theme"
# Swap the app for a stub that prints GTK_THEME, and fake gsettings.
fake=$P/.fake; mkdir -p "$fake"
mv "$P/lib/claude-desktop/claude-desktop" "$fake/real"
# shellcheck disable=SC2016 # the stub expands GTK_THEME when it runs
printf '#!/bin/sh\necho "theme=${GTK_THEME:-}"\n' > "$P/lib/claude-desktop/claude-desktop"
chmod +x "$P/lib/claude-desktop/claude-desktop"
for scheme in prefer-dark default; do
  printf "#!/bin/sh\necho \"'%s'\"\n" "$scheme" > "$fake/gsettings"; chmod +x "$fake/gsettings"
  got=$(env -u GTK_THEME PATH="$fake:$PATH" "$P/bin/claude-desktop")
  want=theme=; [ "$scheme" = prefer-dark ] && want=theme=Adwaita:dark
  check "$scheme gives '$want' (got '$got')" test "$got" = "$want"
done
got=$(GTK_THEME=Custom PATH="$fake:$PATH" "$P/bin/claude-desktop")
check "user GTK_THEME kept (got '$got')" test "$got" = theme=Custom

echo "== links Claude opens drop CHROME_DESKTOP"
# Claude runs xdg-open from its PATH; ours must come first and hand off without CHROME_DESKTOP.
# shellcheck disable=SC2016 # the stubs expand their variables when they run
printf '#!/bin/sh\ncommand -v xdg-open\n' > "$P/lib/claude-desktop/claude-desktop"
check "launcher puts the shim first on PATH" test "$("$P/bin/claude-desktop")" = "$P/lib/claude-desktop-rpm/xdg-open"
# shellcheck disable=SC2016
printf '#!/bin/sh\necho "args=$# open=$* desktop=${CHROME_DESKTOP:-}"\n' > "$fake/xdg-open"; chmod +x "$fake/xdg-open"
shim=$P/lib/claude-desktop-rpm
sed -i "s|/usr/bin/xdg-open|$fake/xdg-open|" "$shim/xdg-open"
mkdir "$fake/front"
# Tools such as fnm put their folder in front of the shim's, and a shim that looks xdg-open up on PATH then finds itself.
for path in "$shim:$fake" "$fake/front:$shim:$fake" "$shim:$fake/front:$shim:$fake"; do
  for d in com.anthropic.Claude.desktop com.anthropic.Claude-work.desktop; do
    got=$(CHROME_DESKTOP=$d PATH="$path:$PATH" timeout 5 "$shim/xdg-open" "https://x y" || echo "exit $?")
    check "shim opens the link once, without $d, with PATH=${path//$P/} (got '$got')" test "$got" = "args=1 open=https://x y desktop="
  done
done
got=$(CHROME_DESKTOP=chromium-browser.desktop "$shim/xdg-open" https://x)
check "shim keeps another program's CHROME_DESKTOP (got '$got')" test "$got" = "args=1 open=https://x desktop=chromium-browser.desktop"

echo "== links: the /usr/local/bin xdg-open drops only Claude's CHROME_DESKTOP"
# Newer app builds keep only root-owned folders on PATH; cmd_links installs this one there.
bash -c 'source "$1"; link_shim' _ "$SCRIPT" | sed "s|/usr/bin/xdg-open|$fake/xdg-open|" > "$fake/root-shim"
for d in com.anthropic.Claude.desktop com.anthropic.Claude-work.desktop; do
  got=$(CHROME_DESKTOP=$d sh "$fake/root-shim" "https://x y")
  check "drops $d (got '$got')" test "$got" = "args=1 open=https://x y desktop="
done
got=$(CHROME_DESKTOP=chromium-browser.desktop sh "$fake/root-shim" https://x)
check "keeps another program's CHROME_DESKTOP (got '$got')" test "$got" = "args=1 open=https://x desktop=chromium-browser.desktop"
# shellcheck disable=SC2016 # the bash -c snippet expands its own $1
check "links runs sudo only for that one file" \
  bash -c 'test "$(sed -n "/^cmd_links() {/,/^}/p" "$1" | grep -E "^\s*sudo " | sed "s/^\s*//")" = "sudo install -D -m 755 \"\$tmp\" /usr/local/bin/xdg-open"' _ "$SCRIPT"

echo "== profiles"
printf '#!/bin/sh\n# Written by claude-desktop-rpm.\n' > "$P/bin/claude-desktop" # a launcher from before profiles
"$SCRIPT" profile add work >/dev/null
check "profile add upgrades an old launcher" grep -q -- --profile "$P/bin/claude-desktop"
e=$P/share/applications/com.anthropic.Claude-work.desktop
check "profile menu entry" grep -q '^Name=Claude (work)$' "$e"
check "every Exec passes --profile" test "$(grep -c "^Exec=$P/bin/claude-desktop --profile work" "$e")" = "$(grep -c '^Exec=' "$e")"
check "default entry keeps the claude:// handler" bash -c "! grep -q MimeType '$e'"
check "profile list" test "$("$SCRIPT" profile list)" = work
touch "$P/share/applications/com.anthropic.Claude-\$(touch pwned).desktop" # must be neither offered nor run
(cd "$fake" && offers "work" profile remove '')
check "Tab does not run a profile entry's file name" test ! -e "$fake/pwned"
rm "$P/share/applications/com.anthropic.Claude-\$(touch pwned).desktop"
check "bad profile name rejected" bash -c "! '$SCRIPT' profile add ../x 2>/dev/null"
check "remove of a missing profile fails" bash -c "! '$SCRIPT' profile remove nope 2>/dev/null"
# shellcheck disable=SC2016 # the stub expands $* when it runs
printf '#!/bin/sh\necho "args=$*"\n' > "$P/lib/claude-desktop/claude-desktop"
dir=$XDG_CONFIG_HOME/Claude-work
store=--password-store=gnome-libsecret # the launcher adds it on every desktop but KDE
check "launcher gives the profile its own data folder" test "$("$P/bin/claude-desktop" --profile work)" = "args=--user-data-dir=$dir $store"
check "launcher rejects a bad profile name" bash -c "! '$P/bin/claude-desktop' --profile ../x 2>/dev/null"
check "GNOME skips the Quick Entry shortcut prompt" test "$(XDG_CURRENT_DESKTOP=ubuntu:GNOME "$P/bin/claude-desktop" x)" = "args=$store --disable-features=GlobalShortcutsPortal x"
check "KDE keeps both to the app" test "$(XDG_CURRENT_DESKTOP=KDE "$P/bin/claude-desktop" x)" = "args=x"
check "sway uses the Secret Service" test "$(XDG_CURRENT_DESKTOP=sway "$P/bin/claude-desktop" x)" = "args=$store x"
check "no desktop set uses the Secret Service" test "$(env -u XDG_CURRENT_DESKTOP -u KDE_FULL_SESSION "$P/bin/claude-desktop" x)" = "args=$store x"
check "KDE_FULL_SESSION alone counts as KDE" test "$(env -u XDG_CURRENT_DESKTOP KDE_FULL_SESSION=true "$P/bin/claude-desktop" x)" = "args=x"
check "a --password-store you pass is kept alone" test "$(XDG_CURRENT_DESKTOP=sway "$P/bin/claude-desktop" --password-store=basic x)" = "args=--password-store=basic x"
check "link goes to default while the profile is closed" test "$("$P/bin/claude-desktop" claude://x)" = "args=$store claude://x"
bash -c "exec -a '$fake/app --user-data-dir=$dir' sleep 120" & running=$!
for _ in $(seq 50); do pgrep -f -- "Claude-work 120" >/dev/null && break; sleep 0.1; done
check "link goes to the open profile" test "$("$P/bin/claude-desktop" claude://x)" = "args=--user-data-dir=$dir $store claude://x"
check "remove refuses while the profile is open" bash -c "! '$SCRIPT' profile remove work 2>/dev/null"
"$P/bin/claude-desktop" >/dev/null
check "plain launch makes links go to default again" test "$("$P/bin/claude-desktop" claude://x)" = "args=$store claude://x"
kill "$running"; wait "$running" 2>/dev/null || true; running=
"$SCRIPT" profile remove work >/dev/null
check "profile removed" test ! -e "$e"
"$SCRIPT" profile add home >/dev/null # left for uninstall to remove
mv "$fake/real" "$P/lib/claude-desktop/claude-desktop"

echo "== update while Claude is open is staged, then applied at launch"
app=$P/lib/claude-desktop/claude-desktop
mv "$app" "$fake/real"
printf '#!/bin/sh\n' > "$app"
# A process whose command line starts with the app path. Not a copy of sleep: on runners where
# sleep is a multicall coreutils binary, a renamed copy exits with "unknown program".
bash -c "exec -a '$app' sleep 120" & running=$!
echo 0.0.1 > "$P/lib/claude-desktop/.deb-version"
check "update refuses while open" bash -c "! '$SCRIPT' update >/dev/null 2>&1"
"$SCRIPT" update --auto >/dev/null
check "--auto stages instead" test "$(cat "$P/lib/claude-desktop.staged/version" 2>/dev/null)" = "$v"
check "app untouched while open" test "$(cat "$P/lib/claude-desktop/.deb-version")" = 0.0.1
check "--auto does not download twice" grep -q "already downloaded" <<< "$("$SCRIPT" update --auto)"
check "apply-staged waits while open" bash -c "'$P/bin/claude-desktop-rpm' apply-staged; test -d '$P/lib/claude-desktop.staged'"
kill "$running"; wait "$running" 2>/dev/null || true
check "launcher applies staged updates" grep -q 'apply-staged' "$P/bin/claude-desktop"
"$P/bin/claude-desktop-rpm" apply-staged
check "staged version installed" test "$(cat "$P/lib/claude-desktop/.deb-version")" = "$v"
check "stage cleared" test ! -e "$P/lib/claude-desktop.staged"
check "real app back in place" cmp -s "$fake/real" "$app"

echo "== self-update from the latest GitHub release"
check "self-update runs" bash -c "'$SCRIPT' self-update >/dev/null"
sums=$(curl -fsSL --retry 3 https://github.com/ajithakdev/claude-desktop-rpm/releases/latest/download/SHA256SUMS)
check "installed script matches the release checksum" test "$(sha256sum < "$P/bin/claude-desktop-rpm" | cut -d' ' -f1)" = "${sums%% *}"
check "second run is a no-op" grep -q "already the latest release" <<< "$("$SCRIPT" self-update)"

echo "== doctor"
check "doctor runs" bash -c "'$SCRIPT' doctor >/dev/null"
d=$(XDG_CURRENT_DESKTOP=KDE "$SCRIPT" doctor 2>&1)
check "doctor skips the GNOME search provider off GNOME" bash -c '! grep -q "search provider" <<< "$1"' _ "$d"
check "doctor lists the GNOME search provider on GNOME" grep -q "search provider" <<< "$(XDG_CURRENT_DESKTOP=GNOME "$SCRIPT" doctor 2>&1)"
d=$(XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=COSMIC "$SCRIPT" doctor 2>&1)
# The probe passes where a GlobalShortcuts portal answers; otherwise the COSMIC hint must show.
check "doctor gives COSMIC its own Quick Entry hint" bash -c 'grep -q "ok    Quick Entry" <<< "$1" || grep -q "COSMIC.s portal" <<< "$1"' _ "$d"
# A fake busctl prints $BUS as its name list, so the KWallet check runs without a real session bus.
b=$P/.busctl; mkdir -p "$b"
printf '#!/bin/sh\nprintf "%%s\\n" "$BUS"\n' > "$b/busctl"; chmod +x "$b/busctl"
d=$(BUS="org.kde.kwalletd6 - - - (activatable) - -" PATH=$b:$PATH XDG_CURRENT_DESKTOP=KDE "$SCRIPT" doctor 2>&1)
check "doctor on KDE: KWallet activatable is ok" grep -q "ok    KDE Wallet" <<< "$d"
d=$(BUS="org.freedesktop.secrets 1318 gnome-keyring-d" PATH=$b:$PATH XDG_CURRENT_DESKTOP=KDE "$SCRIPT" doctor 2>&1)
check "doctor on KDE without KWallet warns and offers --password-store=basic" bash -c 'grep -q "warn  no KDE Wallet" <<< "$1" && grep -q -- "--password-store=basic" <<< "$1"' _ "$d"
d=$(BUS="" PATH=$b:$PATH env -u XDG_CURRENT_DESKTOP KDE_FULL_SESSION=true "$SCRIPT" doctor 2>&1)
check "doctor counts KDE_FULL_SESSION alone as KDE" grep -q "warn  no KDE Wallet" <<< "$d"
d=$(BUS="" PATH=$b:$PATH XDG_CURRENT_DESKTOP=GNOME "$SCRIPT" doctor 2>&1)
check "doctor off KDE keeps the Secret Service check" bash -c 'grep -q "keyring (sign-in is saved)\|no keyring" <<< "$1" && ! grep -q "KDE Wallet" <<< "$1"' _ "$d"

echo "== distro: Tumbleweed and Leap get zypper, everything else stays on dnf"
o=$P/.os; mkdir -p "$o"
printf 'NAME="openSUSE Tumbleweed"\nID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"\n' > "$o/tw"
printf 'NAME="openSUSE Leap"\nID="opensuse-leap"\nID_LIKE="suse opensuse"\n' > "$o/leap"
printf 'NAME="Fedora Linux"\nID=fedora\n' > "$o/fedora"
distro_of() { CLAUDE_DESKTOP_OS_RELEASE=$1 bash -c 'source "$1"; echo "$DISTRO $PKG $GPG_PKG $OVMF_PKG"' _ "$SCRIPT"; }
check "Tumbleweed: zypper, gpg2, qemu-ovmf-x86_64" test "$(distro_of "$o/tw")" = "suse zypper gpg2 qemu-ovmf-x86_64"
check "Leap: same as Tumbleweed" test "$(distro_of "$o/leap")" = "suse zypper gpg2 qemu-ovmf-x86_64"
check "Fedora: dnf, gnupg2, edk2-ovmf" test "$(distro_of "$o/fedora")" = "fedora dnf gnupg2 edk2-ovmf"
check "no os-release: Fedora" test "$(distro_of "$o/missing")" = "fedora dnf gnupg2 edk2-ovmf"
printf 'ID=fedora\nID=opensuse-leap\n' > "$o/two-ids"
check "two ID lines: the first one counts" test "$(distro_of "$o/two-ids")" = "fedora dnf gnupg2 edk2-ovmf"
check "the missing-tools hint names zypper and gawk on Tumbleweed" \
  bash -c 'CLAUDE_DESKTOP_OS_RELEASE=$1 bash -c "source \"\$1\"; need no-such-tool" _ "$2" 2>&1 | grep -q "sudo zypper install curl gpg2 gawk"' _ "$o/tw" "$SCRIPT"

echo "== cowork on aarch64"
arm=$o/arm; mkdir -p "$arm"
printf '#!/bin/sh\necho aarch64\n' > "$arm/uname"
printf '#!/bin/sh\necho "unexpected sudo" >&2\nexit 1\n' > "$arm/sudo"
chmod +x "$arm/uname" "$arm/sudo"
if out=$(PATH=$arm:$PATH "$SCRIPT" cowork 2>&1); then fail "cowork succeeded on aarch64"; fi
check "cowork on aarch64 gives one error pointing to #4" \
  test "$out" = "error: Cowork is not supported on aarch64 yet; see issue #4 in the claude-desktop-rpm repository on GitHub"
d=$(PATH=$arm:$PATH "$SCRIPT" doctor 2>&1)
check "doctor on aarch64 explains why Cowork is unavailable" grep -q "not supported on aarch64 yet" <<< "$d"
check "doctor --report on aarch64 keeps the pointer to #4" \
  grep -qF "${out#error: }" <<< "$(PATH=$arm:$PATH "$SCRIPT" doctor --report 2>&1)"
check "doctor on aarch64 skips the x86 checks" bash -c '! grep -Eq "QEMU|UEFI firmware|kvm|vsock|virtiofsd" <<< "$1"' _ "$d"

echo "== cowork links only where nothing is, or relinks its own links"
l=$o/links; mkdir -p "$l/dir"; : > "$l/fw"; : > "$l/other"; : > "$l/real"
ln -s "$l/gone" "$l/dangling"; ln -s "$l/fw" "$l/ours"; ln -s "$l/other" "$l/foreign"
ln -s "$l/fw-gone" "$l/ours-dangling"
may_link() { bash -c 'source "$1"; ovmf_ok "$2" "$3"' _ "$SCRIPT" "$1" "$l/fw"; }
must_skip() { ! may_link "$1"; }
check "missing: links" may_link "$l/none"
check "someone else's dangling link: leaves it" must_skip "$l/dangling"
check "already our link: relinks" may_link "$l/ours"
check "our link, now dangling: relinks" bash -c 'source "$1"; ovmf_ok "$2" "$3"' _ "$SCRIPT" "$l/ours-dangling" "$l/fw-gone"
check "someone else's link: leaves it" must_skip "$l/foreign"
check "a real file: leaves it" must_skip "$l/real"
check "a folder: leaves it" must_skip "$l/dir"

echo "== both firmware links judged together (cowork, doctor and the uninstall hint use this)"
fw2=$o/fw2; mkdir -p "$fw2"; : > "$fw2/code.bin"; : > "$fw2/vars.bin"
# Prints the pair's state and whether doctor would call it ok.
pair_state() {
  bash -c 'source "$1"; SUSE_OVMF_CODE=$2/code.bin SUSE_OVMF_VARS=$2/vars.bin
    st=$(ovmf_state "$3/c" "$3/v"); if suse_ovmf_ready "$3/c" "$3/v"; then echo "$st ok"; else echo "$st warn"; fi' _ "$SCRIPT" "$fw2" "$1"
}
pair() { mkdir -p "$o/pair-$1"; echo "$o/pair-$1"; }
d=$(pair both); ln -s "$fw2/code.bin" "$d/c"; ln -s "$fw2/vars.bin" "$d/v"
check "both ours: doctor ok, uninstall hint, cowork changes nothing" test "$(pair_state "$d")" = "ours ok"
d=$(pair vars-missing); ln -s "$fw2/code.bin" "$d/c"
check "CODE ours, VARS missing: doctor warns, no uninstall hint, cowork links both" test "$(pair_state "$d")" = "free warn"
d=$(pair vars-foreign); ln -s "$fw2/code.bin" "$d/c"; : > "$d/v"
check "CODE ours, VARS someone else's: doctor warns, no uninstall hint, cowork leaves both" test "$(pair_state "$d")" = "taken warn"
d=$(pair none)
check "neither there: doctor warns, cowork links both" test "$(pair_state "$d")" = "free warn"
blocked() { bash -c 'source "$1"; ovmf_dir_blocked "$2"' _ "$SCRIPT" "$1"; }
not_blocked() { ! blocked "$1"; }
ln -s "$l/gone" "$l/dir-dangling"
check "/usr/share/OVMF as a file: cowork stops before sudo" blocked "$l/real"
check "/usr/share/OVMF as a link to nowhere: cowork stops before sudo" blocked "$l/dir-dangling"
ln -s "$l/dir" "$l/dir-link"
check "/usr/share/OVMF as a link to a folder: cowork stops before sudo" blocked "$l/dir-link"
check "a folder is not blocked" not_blocked "$l/dir"
check "a missing path is not blocked" not_blocked "$l/none"

# Runs cowork with sudo replaced by a recorder, so nothing on this machine changes. An optional
# third argument fixes what ovmf_state answers, so every branch runs whatever is on this host.
cowork_dry() { # os-release, firmware dir, [ours|free|taken]
  CLAUDE_DESKTOP_OS_RELEASE=$1 bash -c 'source "$1"; ARCH=amd64; SUSE_OVMF_CODE=$2/code.bin SUSE_OVMF_VARS=$2/vars.bin
    st=$3; if [ -n "$st" ]; then ovmf_state() { echo "$st"; }; fi
    sudo() { echo "sudo $*"; }; cmd_cowork' _ "$SCRIPT" "$2" "${3:-}" 2>&1
}
if [ -e /dev/kvm ] && { [ -d /usr/share/OVMF ] || { [ ! -e /usr/share/OVMF ] && [ ! -L /usr/share/OVMF ]; }; }; then
  fw=$o/fw; mkdir -p "$fw"; : > "$fw/code.bin"; : > "$fw/vars.bin"
  out=$(cowork_dry "$o/tw" "$fw" free)
  check "Tumbleweed cowork runs to the end" grep -q "Cowork prerequisites ready" <<< "$out"
  check "Tumbleweed cowork installs openSUSE's packages" grep -qx "sudo zypper install -y qemu-x86 qemu-ovmf-x86_64 virtiofsd" <<< "$out"
  check "Tumbleweed cowork never calls dnf" bash -c '! grep -q dnf <<< "$1"' _ "$out"
  check "free: links both firmware files" \
    bash -c 'grep -qx "sudo ln -sfn $2/code.bin /usr/share/OVMF/OVMF_CODE.fd" <<< "$1" && grep -qx "sudo ln -sfn $2/vars.bin /usr/share/OVMF/OVMF_VARS.fd" <<< "$1"' _ "$out" "$fw"
  out=$(cowork_dry "$o/tw" "$fw" ours)
  check "already ours (a rerun): no sudo mkdir or ln, and says so" \
    bash -c '! grep -qE "sudo (mkdir|ln)" <<< "$1" && grep -q "already linked" <<< "$1" && grep -q "prerequisites ready" <<< "$1"' _ "$out"
  out=$(cowork_dry "$o/tw" "$fw" taken)
  check "someone else's files: no sudo mkdir or ln, and says so" \
    bash -c '! grep -qE "sudo (mkdir|ln)" <<< "$1" && grep -q "leaving them alone" <<< "$1" && grep -q "prerequisites ready" <<< "$1"' _ "$out"
  out=$(cowork_dry "$o/tw" "$o/nofw" || true)
  check "missing openSUSE firmware stops cowork before any link" \
    bash -c 'grep -q "code.bin missing" <<< "$1" && ! grep -qE "sudo (mkdir|ln)|prerequisites ready" <<< "$1"' _ "$out"
  out=$(cowork_dry "$o/fedora" "$fw")
  check "Fedora cowork runs to the end" grep -q "Cowork prerequisites ready" <<< "$out"
  check "Fedora cowork still installs Fedora's packages" grep -qx "sudo dnf install -y qemu-system-x86-core edk2-ovmf virtiofsd" <<< "$out"
  check "Fedora cowork never links under /usr/share/OVMF" bash -c '! grep -qE "sudo (zypper|mkdir|ln)" <<< "$1"' _ "$out"
else
  echo "  skip: cowork dry runs (no /dev/kvm here, or /usr/share/OVMF isn't a folder)"
fi

has() { local text=$1; shift; for w in "$@"; do [[ $text == *"$w"* ]] || return 1; done; }
report=$("$SCRIPT" doctor --report)
check "doctor --report is one <details> block with the system and the checks" \
  has "$report" "<details>" "OS: " "Narrowed PATH:" "Claude Desktop" "Cowork" "</details>"
check "doctor --report shows the script's version and checksum" \
  has "$report" "Script:     $own, sha256 $(sha256sum < "$SCRIPT" | cut -c1-16)"
check "doctor --report never prints the home path" bash -c "! grep -qF '$HOME'" <<< "$report"
scrubbed=$(echo "open $HOME/x for a.b@example.com id 123e4567-e89b-12d3-a456-426614174000 tok abcdefghijklmnopqrstuvwxyz0123456789 url /login?code=s3cret&state=x end /var/home/$(id -un)/y accessToken=abc12 https://claude.ai/cb#tok=zz" |
  bash -c 'source "$1"; redact' _ "$SCRIPT")
check "redact scrubs home paths, email, UUID, tokens, secret key=value, URL query and fragment" \
  test "$scrubbed" = "open ~/x for <email> id <id> tok <id> url /login?<query> end ~/y accessToken=<redacted> https://claude.ai/cb#<fragment>"
cfg=$(mktemp -d); mkdir -p "$cfg/Claude/logs"
printf '2026-01-01 00:00:0%s %s\n' 1 "[warn] same" 2 "[warn] same" 3 "[warn] same" 4 "[info] skip me" \
  5 "[info] [Auth] Using system browser for: /login" > "$cfg/Claude/logs/main.log"
logpart=$(XDG_CONFIG_HOME=$cfg "$SCRIPT" doctor --report | sed -n '/^App log/,$p')
check "the log part keeps errors, warnings and sign-in steps, and collapses repeats" \
  has "$logpart" "[warn] same" "(repeated 3 times)" "Using system browser"
check "the log part drops other info lines" bash -c '! grep -q "skip me"' <<< "$logpart"
rm -rf "$cfg"

echo "== uninstall"
out=$("$SCRIPT" uninstall); echo "$out"
if [ "$(readlink /usr/share/OVMF/OVMF_CODE.fd)" = /usr/share/qemu/ovmf-x86_64-4m-code.bin ] &&
  [ "$(readlink /usr/share/OVMF/OVMF_VARS.fd)" = /usr/share/qemu/ovmf-x86_64-4m-vars.bin ]; then
  check "uninstall says how to remove the openSUSE firmware links" grep -qF "sudo rm /usr/share/OVMF/OVMF_CODE.fd" <<< "$out"
fi
for f in lib/claude-desktop lib/claude-desktop-rpm bin/claude-desktop bin/claude-desktop-rpm share/applications/com.anthropic.Claude.desktop \
  share/applications/com.anthropic.Claude-home.desktop .config/claude-desktop-rpm/last-profile \
  share/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini share/dbus-1/services/com.anthropic.Claude.SearchProvider.service \
  share/bash-completion/completions/claude-desktop-rpm; do
  check "removed $f" test ! -e "$P/$f"
done

echo "PASS ($pass checks)"
