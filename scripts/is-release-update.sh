#!/bin/sh
# is-release-update.sh BASE says whether the commits between BASE and HEAD do
# nothing but move the formula to a newer release of Differently.
#
# The answer is yes when all of this holds:
#
#   - only Formula/differently.rb and README.md changed;
#   - the formula names a higher version than it did at BASE;
#   - both files are, byte for byte, what scripts/update-formula.sh writes
#     for that release on top of the files at BASE.
#
# On yes it prints the release and exits 0. On no it says why and exits 1.
# The check workflow approves a pull request on yes. It runs the copy of this
# script that the base branch holds, so a pull request cannot change the rule
# that approves it.
#
# Run it in the checkout to judge. It reads releases the way
# scripts/update-formula.sh does.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

no() {
  printf 'not a release update: %s\n' "$*" >&2
  exit 1
}

[ $# = 1 ] || no "usage: is-release-update.sh BASE"
base=$(git merge-base "$1" HEAD) || no "$1 and HEAD share no history"

changed=$(git diff --name-only "$base" HEAD)
[ -n "$changed" ] || no "nothing changed"
for file in $changed; do
  case "$file" in
    Formula/differently.rb | README.md) ;;
    *) no "$file changed" ;;
  esac
done

tag_of() { sed -n 's/^  tag = "\(.*\)"$/\1/p'; }
old=$(git show "$base:Formula/differently.rb" | tag_of)
new=$(git show "HEAD:Formula/differently.rb" | tag_of)
[ -n "$old" ] || no "the formula at the base names no release"
[ -n "$new" ] || no "the formula names no release"
[ "$new" != "$old" ] || no "the formula still names $old"
[ "$(printf '%s\n%s\n' "$old" "$new" | "$here/update-formula.sh" --newest-of)" = "$new" ] ||
  no "$new is not above $old"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/base/Formula" "$tmp/head/Formula"
for file in Formula/differently.rb README.md; do
  git show "$base:$file" >"$tmp/base/$file"
  git show "HEAD:$file" >"$tmp/head/$file"
done
TAP_ROOT="$tmp/base" "$here/update-formula.sh" "$new" >/dev/null ||
  no "scripts/update-formula.sh could not write $new"
for file in Formula/differently.rb README.md; do
  cmp -s "$tmp/base/$file" "$tmp/head/$file" ||
    no "$file is not what scripts/update-formula.sh writes for $new"
done

printf '%s\n' "$new"
