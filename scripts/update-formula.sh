#!/bin/sh
# update-formula.sh points Formula/differently.rb and README.md at a release
# of Differently.
#
#   scripts/update-formula.sh                  the newest release
#   scripts/update-formula.sh v0.1.0           that release
#   scripts/update-formula.sh --check v0.1.0   write nothing; fail when the
#                                              files are not what the script
#                                              writes for that release
#   scripts/update-formula.sh --newest-of      print the highest of the tags
#                                              read from standard input
#
# It writes the tag, the four checksums from the release's checksums.txt and
# the release link in the README, then prints the tag. It writes nothing when
# a step fails. It needs curl and jq.
#
# GH_TOKEN or GITHUB_TOKEN, when set, is sent to api.github.com only.
# TAP_ROOT names another copy of the tap to rewrite. RELEASES_URL and
# DOWNLOAD_URL name another place to read releases from; the tests use them.
set -eu

REPO="different-ai/differently"
RELEASES_URL="${RELEASES_URL:-https://api.github.com/repos/$REPO/releases?per_page=100}"
DOWNLOAD_URL="${DOWNLOAD_URL:-https://github.com/$REPO/releases/download}"
RELEASE_PAGE="https://github.com/$REPO/releases/tag"
ROOT="${TAP_ROOT:-$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)}"
FORMULA="$ROOT/Formula/differently.rb"
README="$ROOT/README.md"

fail() {
  printf 'update-formula: %s\n' "$*" >&2
  exit 1
}

# fetch URL writes the response body to stdout. The token goes to curl on
# standard input, so it is not in the list of running programs.
fetch() {
  token="${GH_TOKEN:-${GITHUB_TOKEN:-}}"
  case "$1" in
    https://api.github.com/*)
      if [ -n "$token" ]; then
        printf 'header = "Authorization: Bearer %s"\n' "$token" |
          curl -fsSL --retry 3 -K - -H "Accept: application/vnd.github+json" "$1"
        return
      fi
      ;;
  esac
  curl -fsSL --retry 3 "$1"
}

# newest_of reads release tags, one per line, and prints the highest version.
# Numbers compare as numbers, so rc.10 is above rc.9, and a release is above
# its own candidates. Anything that is not vMAJOR.MINOR.PATCH is skipped.
# It is the ordering of install.sh in different-ai/differently, so both ways
# to install choose the same release.
newest_of() {
  LC_ALL=C awk '
    function key(tag,    v, pre, i, n, m, parts, ids, k) {
      v = tag
      sub(/^v/, "", v)
      sub(/\+.*$/, "", v)
      pre = ""
      i = index(v, "-")
      if (i > 0) {
        pre = substr(v, i + 1)
        v = substr(v, 1, i - 1)
      }
      n = split(v, parts, ".")
      k = ""
      for (i = 1; i <= 3; i++) k = k sprintf("%09d.", (i <= n ? parts[i] : 0) + 0)
      if (pre == "") return k "~"
      m = split(pre, ids, ".")
      k = k "-"
      for (i = 1; i <= m; i++) k = k (ids[i] ~ /^[0-9]+$/ ? sprintf("%09d", ids[i] + 0) : ids[i]) "."
      return k
    }
    /^v[0-9]+\.[0-9]+\.[0-9]+([-+][A-Za-z0-9.+-]*)?$/ {
      k = key($0)
      if (best == "" || k > bestkey) {
        best = $0
        bestkey = k
      }
    }
    END { if (best != "") print best }
  '
}

check=""
tag=""
for arg in "$@"; do
  case "$arg" in
    --newest-of)
      newest_of
      exit 0
      ;;
    --check) check=1 ;;
    -*) fail "unknown option $arg" ;;
    *) tag="$arg" ;;
  esac
done

command -v curl >/dev/null 2>&1 || fail "curl is needed"
command -v jq >/dev/null 2>&1 || fail "jq is needed"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if [ -z "$tag" ]; then
  # GitHub lists the releases of one day by name, which puts rc.9 before
  # rc.10, so the highest version in the list is taken, not the first one.
  # A draft is not a release yet.
  fetch "$RELEASES_URL" >"$tmp/releases.json" || fail "the release list did not answer: $RELEASES_URL"
  jq -r '.[] | select(.draft | not) | .tag_name' "$tmp/releases.json" >"$tmp/tags" ||
    fail "the release list is not the JSON that was expected"
  tag=$(newest_of <"$tmp/tags")
  [ -n "$tag" ] || fail "the release list names no version"
elif [ "$(printf '%s\n' "$tag" | newest_of)" != "$tag" ]; then
  fail "$tag is not a version such as v0.1.0 or v0.1.0-rc.10"
fi

fetch "$DOWNLOAD_URL/$tag/checksums.txt" >"$tmp/checksums.txt" ||
  fail "release $tag has no checksums.txt"

# The formula names each archive in a url line and its checksum in the
# sha256 line after it. Each checksum is replaced by the one checksums.txt
# gives for that archive, so the order of the blocks does not matter.
awk -v tag="$tag" '
  function bad(msg) {
    print "update-formula: " msg > "/dev/stderr"
    failed = 1
  }
  BEGIN { n = split("darwin_arm64 darwin_amd64 linux_arm64 linux_amd64", platforms, " ") }
  FILENAME == ARGV[1] {
    name = $2
    sub(/^\*/, "", name)
    for (i = 1; i <= n; i++) {
      if (name != "differently_" tag "_" platforms[i] ".tar.gz") continue
      if (length($1) != 64 || $1 ~ /[^0-9a-f]/) bad("checksums.txt has no SHA-256 for " name)
      else sum[platforms[i]] = $1
    }
    next
  }
  /^  tag = "[^"]*"$/ {
    $0 = "  tag = \"" tag "\""
    tags++
  }
  /^ *url "/ {
    platform = ""
    for (i = 1; i <= n; i++) if (index($0, "_" platforms[i] ".tar.gz\"") > 0) platform = platforms[i]
  }
  /^ *sha256 "/ {
    if (platform == "") bad("a sha256 line in the formula follows no archive url")
    else if (!(platform in sum)) bad("checksums.txt of " tag " does not list the " platform " archive")
    else {
      sub(/"[^"]*"/, "\"" sum[platform] "\"")
      written[platform]++
    }
    platform = ""
  }
  { print }
  END {
    if (tags != 1) bad("the formula should have one tag line, and has " tags + 0)
    for (i = 1; i <= n; i++)
      if (written[platforms[i]] != 1) bad("the formula should have one sha256 line for " platforms[i])
    exit failed
  }
' "$tmp/checksums.txt" "$FORMULA" >"$tmp/differently.rb" || fail "the formula was not rewritten"

link="[$tag]($RELEASE_PAGE/$tag)"
sed "s|\\[v[^]]*]($RELEASE_PAGE/[^)]*)|$link|" "$README" >"$tmp/README.md"
[ "$(grep -c -F "$link" "$tmp/README.md")" = 1 ] ||
  fail "README.md should link to the release once, as [vX.Y.Z]($RELEASE_PAGE/vX.Y.Z)"

if [ -n "$check" ]; then
  same=1
  diff -u "$FORMULA" "$tmp/differently.rb" >&2 || same=""
  diff -u "$README" "$tmp/README.md" >&2 || same=""
  [ -n "$same" ] || fail "the files are not what this script writes for $tag"
else
  cmp -s "$FORMULA" "$tmp/differently.rb" || cat "$tmp/differently.rb" >"$FORMULA"
  cmp -s "$README" "$tmp/README.md" || cat "$tmp/README.md" >"$README"
fi

printf '%s\n' "$tag"
