#!/usr/bin/env bash
# Canary: does Anthropic's repository still pass the script's own checks?
# Writes a report to $1: line 1 is "ok: ..." or "FAIL: <what broke>", then the raw checks.
# Exits 1 when an install would fail. Run by .github/workflows/canary.yml.
set -uo pipefail
out=${1:?usage: canary.sh REPORT}
script="$(cd "$(dirname "$0")/../.." && pwd)/claude-desktop-rpm.sh"
# shellcheck source=/dev/null
source "$script" # functions and REPO/KEY_URL/KEY_FPR only; it also turns on errexit
set +e
dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
base=$REPO/dists/stable

# Raw checks, so the alert says what changed upstream. Only key.asc is in the keyring.
export GNUPGHOME=$dir/gnupg; mkdir -m 700 "$GNUPGHOME"
curl -fsSL --retry 3 -o "$dir/key.asc" "$KEY_URL" && gpg -q --batch --import "$dir/key.asc" 2>/dev/null
code() { curl -sS --retry 3 -o "$dir/$1" -w '%{http_code}' "$base/$1" 2>/dev/null || true; }
sig() { local r; r=$(gpg --batch --no-auto-key-retrieve --verify "$@" 2>&1); grep -oE 'Good signature|BAD signature' <<< "$r" | head -n1 || tail -n1 <<< "$r"; }
raw="InRelease: HTTP $(code InRelease), gpg --verify: $(sig "$dir/InRelease")
Release: HTTP $(code Release), Release.gpg: HTTP $(code Release.gpg), gpg --verify Release.gpg Release: $(sig "$dir/Release.gpg" "$dir/Release")"
unset GNUPGHOME

# The real check: the script's latest_package (pinned key, signature, Valid-Until, Packages checksum).
# Three tries a minute apart, so a blip on the CDN does not page anyone.
passed=
for try in 1 2 3; do
  rm -rf "$dir/real"; mkdir "$dir/real"
  line=$( (latest_package "$dir/real") 2>"$dir/err" ) && passed=1 && break
  [ "$try" = 3 ] || sleep 60
done
if [ -z "$passed" ] || [ -z "$(cut -f2 <<< "$line")" ]; then
  result="FAIL: install check: $(tail -n1 "$dir/err" 2>/dev/null || echo no output)"
else
  IFS=$'\t' read -r version file _ <<< "$line"
  deb=$(curl -sSI --retry 3 -o /dev/null -w '%{http_code}' "$REPO/$file" 2>/dev/null)
  if [ "$deb" = 200 ]; then result="ok: claude-desktop $version passes every check"
  else result="FAIL: newest package $file answers HTTP $deb"; fi
fi
# A fallback warning (for example a BAD InRelease) still installs, but is worth seeing in the report.
if grep -q '^warning:' "$dir/err" 2>/dev/null; then raw="$raw
$(grep '^warning:' "$dir/err")"; fi
printf '%s\n%s\n' "$result" "$raw" | tee "$out"
[ "${result%%:*}" = ok ]
