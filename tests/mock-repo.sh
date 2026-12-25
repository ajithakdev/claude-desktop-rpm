#!/usr/bin/env bash
# Attack tests: a fake apt repository on 127.0.0.1 and full installs into throwaway
# prefixes. Proves every verification step refuses tampered input. Never touches ~/.local.
set -uo pipefail

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/claude-desktop-rpm.sh"
REAL_FPR=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
ARCH=amd64; [ "$(uname -m)" = aarch64 ] && ARCH=arm64
S=$(mktemp -d); SRV=
trap 'if [ -n "$SRV" ]; then kill "$SRV" 2>/dev/null || true; fi; GNUPGHOME=$S/gpg gpgconf --kill gpg-agent 2>/dev/null; rm -rf "$S"' EXIT
PORT=$((20000 + RANDOM % 20000)); URL=http://127.0.0.1:$PORT

# The "attacker" key signs every fake index; some tests pin it to prove the mock itself is valid.
export GNUPGHOME=$S/gpg; mkdir -m 700 "$GNUPGHOME"
gpg -q --batch --passphrase '' --quick-gen-key attacker@example.invalid ed25519 sign never 2>/dev/null
ATK_FPR=$(gpg --with-colons -k attacker@example.invalid 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
gpg -q --armor --export "$ATK_FPR" > "$S/attacker.asc"
curl -fsSL --retry 3 https://downloads.claude.ai/claude-desktop/key.asc -o "$S/anthropic.asc"
cat "$S/anthropic.asc" "$S/attacker.asc" > "$S/both.asc"

# build_repo <key.asc to serve> <version> [tamper] [inline|detached]: a repo with one tiny fake package.
build_repo() {
  local keyfile=$1 version=$2 tamper=${3:-} format=${4:-inline} m=$S/www k=$S/pkg
  local deb=pool/main/c/claude-desktop/claude-desktop_${version}_$ARCH.deb idx=dists/stable/main/binary-$ARCH/Packages
  rm -rf "${m:?}"/* "$k"; mkdir -p "$m/${idx%/*}" "$m/${deb%/*}" "$k/root/usr/lib/claude-desktop" \
    "$k/root/usr/share/applications" "$k/root/usr/share/icons/hicolor/256x256/apps"
  printf '#!/bin/sh\necho fake\n' > "$k/root/usr/lib/claude-desktop/claude-desktop"
  chmod +x "$k/root/usr/lib/claude-desktop/claude-desktop"
  printf '[Desktop Entry]\nName=Claude\nExec=claude-desktop %%u\n' > "$k/root/usr/share/applications/com.anthropic.Claude.desktop"
  : > "$k/root/usr/share/icons/hicolor/256x256/apps/claude-desktop.png"
  (cd "$k" && echo 2.0 > debian-binary && echo 'Package: claude-desktop' > control && tar -cJf control.tar.xz control \
    && tar -cJf data.tar.xz -C root . && ar rc "$m/$deb" debian-binary control.tar.xz data.tar.xz)

  local dsha path=$deb
  dsha=$(sha256sum "$m/$deb" | cut -d' ' -f1)
  [ "$tamper" = deb ] && dsha=$(printf '0%.0s' {1..64})
  [ "$tamper" = path ] && path=pool/main/c/claude-desktop/../../evil.deb
  printf 'Package: claude-desktop\nVersion: %s\nFilename: %s\nSHA256: %s\n' "$version" "$path" "$dsha" > "$m/$idx"
  local psha psize
  psha=$(sha256sum "$m/$idx" | cut -d' ' -f1); psize=$(stat -c%s "$m/$idx")
  [ "$tamper" = packages ] && echo '# tampered' >> "$m/$idx"

  local until=+7 vu
  [ "$tamper" = expired ] && until=-1
  vu="Valid-Until: $(LC_ALL=C date -u -d "$until days" '+%a, %d %b %Y %H:%M:%S UTC')"
  [ "$tamper" = novaliduntil ] && vu=
  local meta=$m/dists/stable
  printf 'Origin: Mock\nSuite: stable\n%s\nSHA256:\n %s %s main/binary-%s/Packages\n' "$vu" "$psha" "$psize" "$ARCH" > "$meta/Release"
  gpg -q --batch -u "$ATK_FPR" --detach-sign -o "$meta/Release.gpg" "$meta/Release" 2>/dev/null
  if [ "$format" = inline ]; then
    gpg -q --batch -u "$ATK_FPR" --clearsign -o "$meta/InRelease" "$meta/Release" 2>/dev/null
    # Leave the detached signature valid to catch fallback after failed inline verification.
    [ "$tamper" != badsig ] || sed -i 's/^Origin: Mock/Origin: Mocc/' "$meta/InRelease"
  elif [ "$tamper" = badsig ]; then
    sed -i 's/^Origin: Mock/Origin: Mocc/' "$meta/Release"
  fi
  cp "$keyfile" "$m/key.asc"
}

# pin <fingerprint>: the script with its URLs pointed at the mock and that key pinned.
pin() {
  sed -e "s|^REPO=.*|REPO=$URL|" -e "s|^SELF_URL=.*|SELF_URL=$URL/self|" -e "s|^KEY_URL=.*|KEY_URL=$URL/key.asc|" -e "s|^KEY_FPR=.*|KEY_FPR=$1|" -e "s/ || sleep 3$/ || sleep 0.1/" \
    "$SCRIPT" > "$S/run.sh"
  chmod +x "$S/run.sh"
}

pass=0 failed=0
# run <what> <installed|refused> <text the output must contain> [prefix to reuse]
run() {
  local p=${4:-$(mktemp -d -p "$S")} out rc got=unexpected
  out=$(env -u GNUPGHOME -u XDG_CONFIG_HOME CLAUDE_DESKTOP_PREFIX="$p" HOME="$p/home" "$S/run.sh" install 2>&1); rc=$?
  if [ "$rc" -ne 0 ]; then got=refused
  elif grep -q '^echo fake' "$p/lib/claude-desktop/claude-desktop" 2>/dev/null; then got=installed; fi
  if [ "$got" = "$2" ] && grep -q "$3" <<< "$out"; then
    echo "  ok: $1 ($got)"; pass=$((pass + 1))
  else
    echo "FAIL: $1 ($got, wanted $2 with '$3')" >&2; tail -3 <<< "$out" >&2; failed=$((failed + 1))
  fi
}

mkdir -p "$S/www"
python3 -I - "$S/www" "$PORT" >/dev/null 2>&1 <<'PY' &
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
import sys

root, port = sys.argv[1:]

class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=root, **kwargs)

    def do_GET(self):
        if self.path == '/dists/stable/InRelease' and (Path(root) / 'inrelease-500').exists():
            self.send_error(500)
        elif self.path == '/dists/stable/Release.gpg' and (Path(root) / 'stale').exists():
            # Mid-publish: the old signature for the first N downloads, then the new one.
            left = int((Path(root) / 'stale').read_text())
            if left > 0:
                (Path(root) / 'stale').write_text(str(left - 1))
                self.path = '/stale.gpg'
            super().do_GET()
        else:
            super().do_GET()

HTTPServer(('127.0.0.1', int(port)), Handler).serve_forever()
PY
SRV=$!
for _ in $(seq 50); do curl -fs "$URL/" >/dev/null && break; sleep 0.1; done

echo "== key.asc without Anthropic's key"
build_repo "$S/attacker.asc" 99.0.0; pin "$REAL_FPR"
run "missing pinned key refused" refused "fingerprint mismatch"

for format in inline detached; do
  echo "== $format signature"
  build_repo "$S/both.asc" 99.0.0 "" "$format"; pin "$REAL_FPR"
  run "second key's signature refused" refused "not signed by Anthropic's key"

  build_repo "$S/attacker.asc" 99.0.0 "" "$format"; pin "$ATK_FPR"
  if [ "$format" = inline ]; then rm "$S/www/dists/stable/Release.gpg"; fi
  keep=$(mktemp -d -p "$S")
  run "clean repo installs" installed "installed Claude Desktop 99.0.0" "$keep"

  build_repo "$S/attacker.asc" 98.0.0 "" "$format"
  run "downgrade refused" refused "older than the installed 99.0.0" "$keep"

  for t in badsig expired novaliduntil packages deb path; do
    case $t in
      badsig) want="signature check failed" ;;
      expired) want="index expired" ;;
      novaliduntil) want="no readable Valid-Until" ;;
      packages) want="Packages index checksum mismatch" ;;
      deb) want="package checksum mismatch" ;;
      path) want="unexpected package path" ;;
    esac
    build_repo "$S/attacker.asc" 99.0.0 "$t" "$format"
    # A bad InRelease next to a good Release.gpg installs; see the section below.
    if [ "$format$t" = inlinebadsig ]; then rm "$S/www/dists/stable/Release.gpg"; fi
    run "tampered $t" refused "$want"
  done
done

echo "== a bad InRelease falls back to Release.gpg, which must verify on its own"
build_repo "$S/attacker.asc" 99.0.0 badsig; pin "$ATK_FPR"
run "bad InRelease, good Release.gpg installs" installed "note: InRelease signature check failed, so Release.gpg was checked instead: valid"
build_repo "$S/attacker.asc" 99.0.0 badsig
sed -i 's/^Origin: Mock/Origin: Mocc/' "$S/www/dists/stable/Release"
run "bad InRelease and bad Release.gpg refused" refused "InRelease signature check failed; Release.gpg: Release.gpg signature check failed"
build_repo "$S/both.asc" 99.0.0 badsig; pin "$REAL_FPR"
run "bad InRelease, Release.gpg from a second key refused" refused "InRelease signature check failed; Release.gpg: Release is not signed"
build_repo "$S/attacker.asc" 99.0.0 expired; pin "$ATK_FPR"
sed -i 's/^Origin: Mock/Origin: Mocc/' "$S/www/dists/stable/InRelease"
run "bad InRelease, expired Release.gpg refused" refused "index expired"
build_repo "$S/attacker.asc" 99.0.0 packages; pin "$ATK_FPR"
sed -i 's/^Origin: Mock/Origin: Mocc/' "$S/www/dists/stable/InRelease"
run "bad InRelease, good Release.gpg, tampered Packages refused" refused "Packages index checksum mismatch"

echo "== Release and Release.gpg from two different uploads"
# stale <n>: the first n downloads of Release.gpg get a real signature, by the pinned key, of an older Release.
stale() {
  build_repo "$S/attacker.asc" 99.0.0 "" detached; pin "$ATK_FPR"
  printf 'Origin: Mock\nSuite: older\n' | gpg -q --batch -u "$ATK_FPR" --detach-sign -o "$S/www/stale.gpg" 2>/dev/null
  echo "$1" > "$S/www/stale"
}
stale 2
run "matches on the third try, installs" installed "installed Claude Desktop 99.0.0"
stale 3
run "never matches in three tries, refused" refused "Release.gpg signature check failed (3 tries"
[ "$(cat "$S/www/stale")" = 0 ] || { echo "FAIL: expected exactly 3 downloads of Release.gpg" >&2; failed=$((failed + 1)); }

echo "== no fallback on other HTTP errors, and only with both files"
build_repo "$S/attacker.asc" 99.0.0 "" detached
touch "$S/www/inrelease-500"
run "HTTP 500 does not fall back" refused "could not download InRelease (HTTP 500, curl exit 22)"
rm "$S/www/inrelease-500" "$S/www/dists/stable/Release.gpg"
run "missing Release.gpg refused" refused "could not download Release\.gpg"
build_repo "$S/attacker.asc" 99.0.0 "" detached
rm "$S/www/dists/stable/Release"
run "missing Release refused" refused 'could not download Release$'

echo "== self-update takes only a release that matches its SHA256SUMS"
# self_update <what> <updated|refused> <text> <sums line tamper: ok|wrong|missing>
self_update() {
  local p; p=$(mktemp -d -p "$S"); mkdir -p "$S/www/self" "$p/bin"
  printf '#!/usr/bin/env bash\necho new release\n' > "$S/www/self/claude-desktop-rpm.sh"
  echo old > "$p/bin/claude-desktop-rpm"
  case $4 in
    ok) (cd "$S/www/self" && sha256sum claude-desktop-rpm.sh > SHA256SUMS) ;;
    wrong) printf '%064d  claude-desktop-rpm.sh\n' 0 > "$S/www/self/SHA256SUMS" ;;
    missing) (cd "$S/www/self" && sha256sum claude-desktop-rpm.sh | sed 's/rpm\.sh$/rpm.sh.bak/' > SHA256SUMS) ;;
  esac
  local out got=refused
  out=$(env -u XDG_CONFIG_HOME CLAUDE_DESKTOP_PREFIX="$p" HOME="$p/home" "$S/run.sh" self-update 2>&1)
  cmp -s "$S/www/self/claude-desktop-rpm.sh" "$p/bin/claude-desktop-rpm" && got=updated
  if [ "$got" = "$2" ] && grep -q "$3" <<< "$out"; then
    echo "  ok: $1 ($got)"; pass=$((pass + 1))
  else
    echo "FAIL: $1 ($got, wanted $2 with '$3')" >&2; tail -3 <<< "$out" >&2; failed=$((failed + 1))
  fi
}
self_update "matching checksum installs" updated "updated .*/bin/claude-desktop-rpm" ok
self_update "wrong checksum refused" refused "script checksum mismatch" wrong
self_update "checksum line for another file refused" refused "script checksum mismatch" missing

[ "$failed" -eq 0 ] || { echo "FAILED ($failed of $((pass + failed)))" >&2; exit 1; }
echo "PASS ($pass checks)"
