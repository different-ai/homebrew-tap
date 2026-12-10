#!/bin/sh
# test.sh runs scripts/update-formula.sh on a copy of the formula and the
# README, and scripts/is-release-update.sh in a repository it makes, against
# a release list and checksums it writes to a temporary folder. It needs no
# network.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
script="$here/update-formula.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

# Every run of the scripts below reads releases from the temporary folder.
export RELEASES_URL="file://$tmp/releases.json"
export DOWNLOAD_URL="file://$tmp/download"
export GH_TOKEN=""
export GITHUB_TOKEN=""

pass() { printf 'ok    %s\n' "$1"; }
flunk() {
  printf 'FAIL  %s\n' "$1"
  failed=1
}

# expect NAME WANT GOT
expect() {
  if [ "$2" = "$3" ]; then pass "$1"; else flunk "$1: want '$2', got '$3'"; fi
}

# The cases of test/install/install_test.go in different-ai/differently.
newest() {
  name=$1
  want=$2
  shift 2
  expect "newest: $name" "$want" "$(printf '%s\n' "$@" | "$script" --newest-of)"
}
newest "the order GitHub gave on the day of rc.9 and rc.10" v0.1.0-rc.10 v0.1.0-rc.9 v0.1.0-rc.10 v0.1.0-rc.8
newest "a release is above its own candidates" v0.1.0 v0.1.0-rc.10 v0.1.0 v0.1.0-rc.9
newest "the next version's candidate is above a release" v0.1.1-rc.1 v0.1.0 v0.1.1-rc.1
newest "a candidate is above an alpha" v0.2.0-rc.1 v0.2.0-alpha.9 v0.2.0-rc.1
newest "numbers compare as numbers" v0.10.0 v0.9.0 v0.10.0 v0.2.0
newest "a tag that is no version is skipped" v0.1.0-rc.2 nightly update-feed v0.1.0-rc.2
newest "no version gives nothing" "" nightly update-feed

# sum N prints a SHA-256 that ends in N, so each archive has its own.
sum() { printf '%064d' "$1"; }

# release TAG [MISSING] writes checksums.txt for TAG the way sha256sum lists
# the archives, by name, which is not the order of the formula's blocks.
# MISSING names a platform to leave out.
release() {
  mkdir -p "$tmp/download/$1"
  {
    printf '%s  differently_%s_darwin_amd64.tar.gz\n' "$(sum 2)" "$1"
    printf '%s  differently_%s_darwin_arm64.tar.gz\n' "$(sum 1)" "$1"
    printf '%s  differently_%s_linux_amd64.tar.gz\n' "$(sum 4)" "$1"
    printf '%s  differently_%s_linux_arm64.tar.gz\n' "$(sum 3)" "$1"
  } | grep -v "_${2:-none}\\.tar\\.gz" >"$tmp/download/$1/checksums.txt"
}

# listing writes the release list GitHub's API gives: tag_name and draft.
listing() {
  printf '[' >"$tmp/releases.json"
  sep=""
  for entry in "$@"; do
    draft=false
    case "$entry" in draft:*)
      draft=true
      entry=${entry#draft:}
      ;;
    esac
    printf '%s{"tag_name": "%s", "draft": %s, "assets": []}' "$sep" "$entry" "$draft" >>"$tmp/releases.json"
    sep=", "
  done
  printf ']\n' >>"$tmp/releases.json"
}

# tap makes a fresh copy of the formula and the README in $root.
root="$tmp/tap"
tap() {
  rm -rf "$root"
  mkdir -p "$root/Formula"
  cp "$here/../Formula/differently.rb" "$root/Formula/differently.rb"
  cp "$here/../README.md" "$root/README.md"
}

# update ARGS runs the script on the copy. It prints what the script printed
# and leaves the exit code in $code.
update() {
  code=0
  out=$(TAP_ROOT="$root" "$script" "$@" 2>"$tmp/stderr") || code=$?
}

# sums prints platform=checksum for each archive the formula names.
sums() {
  awk '
    /^ *url "/ { p = $0; sub(/\.tar\.gz".*/, "", p); sub(/.*#\{tag\}_/, "", p) }
    /^ *sha256 "/ { s = $2; gsub(/"/, "", s); printf "%s=%d ", p, s }
  ' "$root/Formula/differently.rb"
}

state() { cat "$root/Formula/differently.rb" "$root/README.md" | cksum; }

page="https://github.com/different-ai/differently/releases/tag"

release v9.0.0-rc.8
release v9.0.0-rc.9
release v9.0.0-rc.10
release v9.9.9
listing v9.0.0-rc.9 v9.0.0-rc.10 v9.0.0-rc.8 nightly draft:v9.9.9

tap
update
expect "the highest version listed is chosen, and a draft is not" "0 v9.0.0-rc.10" "$code $out"
expect "the tag is written" '  tag = "v9.0.0-rc.10"' "$(grep '^  tag = ' "$root/Formula/differently.rb")"
expect "each archive gets its own checksum" \
  "darwin_arm64=1 darwin_amd64=2 linux_arm64=3 linux_amd64=4 " "$(sums)"
expect "the README links to the release once" \
  "1 1" "$(grep -c -F "[v9.0.0-rc.10]($page/v9.0.0-rc.10)" "$root/README.md") $(grep -c -F "$page/" "$root/README.md")"

before=$(state)
update
expect "a second run changes nothing" "0 $before" "$code $(state)"
update --check v9.0.0-rc.10
expect "--check passes on what the script wrote" "0" "$code"

sed 's/^  tag = .*/  tag = "v9.0.0-rc.8"/' "$root/Formula/differently.rb" >"$tmp/edited"
cat "$tmp/edited" >"$root/Formula/differently.rb"
before=$(state)
update --check v9.0.0-rc.10
expect "--check fails on another tag and writes nothing" "1 $before" "$code $(state)"

update v9.0.0-rc.8
expect "a named release is written" \
  '0 v9.0.0-rc.8   tag = "v9.0.0-rc.8"' "$code $out $(grep '^  tag = ' "$root/Formula/differently.rb")"
expect "the README follows a named release" \
  "1" "$(grep -c -F "[v9.0.0-rc.8]($page/v9.0.0-rc.8)" "$root/README.md")"

# refused NAME ARGS runs the script and wants it to fail and write nothing.
refused() {
  name=$1
  shift
  before=$(state)
  update "$@"
  if [ "$code" != 0 ] && [ "$before" = "$(state)" ]; then
    pass "$name"
  else
    flunk "$name: exit code $code, files $([ "$before" = "$(state)" ] && echo unchanged || echo changed)"
  fi
}

tap
release v9.1.0 linux_arm64
refused "a release whose checksums.txt lacks an archive is refused" v9.1.0
refused "a release without checksums.txt is refused" v9.2.0
refused "a name that is no version is refused" nightly
refused "a path in place of a version is refused" ../v9.0.0-rc.8

listing nightly draft:v9.9.9
refused "a list with no published version is refused"
rm "$tmp/releases.json"
refused "a list that does not answer is refused"

listing v9.0.0-rc.10
grep -v '^  tag = ' "$root/Formula/differently.rb" >"$tmp/edited"
cat "$tmp/edited" >"$root/Formula/differently.rb"
refused "a formula without a tag line is refused"

tap
grep -v 'linux_amd64' "$root/Formula/differently.rb" >"$tmp/edited"
cat "$tmp/edited" >"$root/Formula/differently.rb"
refused "a formula with a checksum that follows no archive is refused"

tap
grep -v -F "$page/" "$root/README.md" >"$tmp/edited"
cat "$tmp/edited" >"$root/README.md"
refused "a README without the release link is refused"

# The rest is scripts/is-release-update.sh. It judges commits, so the copy
# becomes a repository whose first commit packages a release.
root="$tmp/repo"
in_repo() {
  git -C "$root" -c user.name=test -c user.email=test@example.invalid \
    -c commit.gpgsign=false "$@"
}
commit() {
  in_repo add -A
  in_repo commit -q -m "$1"
}
# repository TAG starts over with a first commit that packages TAG.
repository() {
  tap
  git init -q "$root"
  update "$1"
  commit "package $1"
  base=$(in_repo rev-parse HEAD)
}
# judge runs the script in the repository, against the first commit. It
# leaves the answer in $verdict: the release on yes, the reason on no.
judge() {
  code=0
  out=$(cd "$root" && "$here/is-release-update.sh" "$base" 2>"$tmp/stderr") || code=$?
  verdict="$code $out$(sed 's/^not a release update: //' "$tmp/stderr")"
}
# edit FILE SED-EXPRESSION changes a file of the repository.
edit() {
  sed "$2" "$root/$1" >"$tmp/edited"
  cat "$tmp/edited" >"$root/$1"
}

listing v9.0.0-rc.9 v9.0.0-rc.10 v9.0.0-rc.8

repository v9.0.0-rc.8
judge
expect "no change is not a release update" "1 nothing changed" "$verdict"

update v9.0.0-rc.10
commit "package v9.0.0-rc.10"
judge
expect "what the script writes for a higher version is a release update" "0 v9.0.0-rc.10" "$verdict"

echo "A line a person added." >>"$root/README.md"
commit "say more"
judge
expect "one more line in the README is not" \
  "1 README.md is not what scripts/update-formula.sh writes for v9.0.0-rc.10" "$verdict"

repository v9.0.0-rc.8
update v9.0.0-rc.9
commit "package v9.0.0-rc.9"
update v9.0.0-rc.10
commit "package v9.0.0-rc.10"
judge
expect "two updates in a row are one release update" "0 v9.0.0-rc.10" "$verdict"

repository v9.0.0-rc.8
update v9.0.0-rc.10
mkdir -p "$root/scripts"
echo "echo yes" >"$root/scripts/is-release-update.sh"
commit "package v9.0.0-rc.10 and change a script"
judge
expect "a release update that also changes another file is not" \
  "1 scripts/is-release-update.sh changed" "$verdict"

repository v9.0.0-rc.8
update v9.0.0-rc.10
edit Formula/differently.rb "s/$(sum 3)/$(sum 5)/"
commit "package v9.0.0-rc.10 with another checksum"
judge
expect "a checksum that is not the release's is not" \
  "1 Formula/differently.rb is not what scripts/update-formula.sh writes for v9.0.0-rc.10" "$verdict"

repository v9.0.0-rc.10
update v9.0.0-rc.8
commit "package v9.0.0-rc.8"
judge
expect "a lower version is not" "1 v9.0.0-rc.8 is not above v9.0.0-rc.10" "$verdict"

repository v9.0.0-rc.8
edit README.md 's/Differently for Homebrew/Differently/'
commit "rename"
judge
expect "a README change alone is not" "1 the formula still names v9.0.0-rc.8" "$verdict"

[ "$failed" = 0 ] || exit 1
echo "all passed"
