#!/usr/bin/env bash
# Release steps shared by `make release` and .github/workflows/release.yml;
# the process is described in docs/development.md#releases.
set -euo pipefail

cd "$(dirname "$0")/.."

# The releases and CHANGELOG.md are rosebase's until another app of the family is released
# (docs/architecture/006-app-family.md#repository-one-pub-workspace).
readonly PUBSPEC=apps/rosebase/pubspec.yaml

# Released versions only: a stable one, or an alpha or beta numbered from 1.
readonly VERSION_PATTERN='^[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)\.[1-9][0-9]*)?$'

usage() {
  cat >&2 <<'EOF'
tool/release.sh prepare <version>   with Unreleased in CHANGELOG.md empty: write a draft there
                                    from the commits since the last tag (git-cliff) and stop;
                                    otherwise move Unreleased to <version>, set it in
                                    pubspec.yaml with the next build number, commit
tool/release.sh verify <tag>        fail unless <tag> is v<pubspec version> and CHANGELOG.md
                                    has notes for it
tool/release.sh notes <version>     print the CHANGELOG.md notes of <version>
EOF
  exit 2
}

die() {
  echo "release: $*" >&2
  exit 1
}

# The `version:` line of pubspec.yaml, without the build number.
pubspec_version() {
  sed -n 's/^version: *\([^+ ]*\).*$/\1/p' "$PUBSPEC"
}

pubspec_build() {
  sed -n 's/^version: *[^+ ]*+\([0-9]*\).*$/\1/p' "$PUBSPEC"
}

# The body of the `## [<name>]` section: up to the next `## ` heading or the
# link references at the end.
section() {
  awk -v name="$1" '
    /^## \[/ { inside = index($0, "## [" name "]") == 1; next }
    /^\[[^]]*\]: / { inside = 0 }
    inside { print }
  ' CHANGELOG.md
}

has_text() {
  grep -q '[^[:space:]]' <<<"$1"
}

# stdin without the blank lines around it.
trim() {
  awk '
    { line[NR] = $0 }
    /[^[:space:]]/ { if (!first) first = NR; last = NR }
    END { for (i = first; i <= last; i++) print line[i] }
  '
}

notes() {
  local version=$1 body
  body=$(section "$version")
  has_text "$body" || die "CHANGELOG.md has no notes for $version"
  trim <<<"$body"
}

prepare() {
  local version=$1
  [[ $version =~ $VERSION_PATTERN ]] ||
    die "'$version' is not a release version: 1.2.0, 1.2.0-beta.1 or 1.2.0-alpha.3"
  # The draft is edited between the two runs: CHANGELOG.md may differ from HEAD.
  [[ -z $(git status --porcelain -- . ':!CHANGELOG.md') ]] ||
    die "the working tree has changes besides CHANGELOG.md; commit or stash them"
  git rev-parse -q --verify "refs/tags/v$version" >/dev/null && die "tag v$version exists"
  has_text "$(section "$version")" && die "CHANGELOG.md already has a section for $version"
  if ! has_text "$(section Unreleased)"; then
    draft
    return
  fi

  local build
  build=$(pubspec_build)
  [[ -n $build ]] || die "pubspec.yaml has no build number (version: x.y.z+N)"
  build=$((build + 1))

  local today
  today=$(date +%Y-%m-%d)
  # The Unreleased heading stays, empty, above the new version's heading.
  awk -v version="$version" -v today="$today" '
    !done && /^## \[Unreleased\]/ {
      print
      print ""
      print "## [" version "] - " today
      done = 1
      next
    }
    { print }
  ' CHANGELOG.md >CHANGELOG.md.tmp
  mv CHANGELOG.md.tmp CHANGELOG.md
  sed -i "s/^version: .*/version: $version+$build/" "$PUBSPEC"

  git add CHANGELOG.md "$PUBSPEC"
  git commit -q -m "chore(release): $version"
  cat <<EOF
Committed chore(release): $version (build $build).

Next:
  1. Push and merge alpha into main through a pull request.
  2. Tag the merged commit on main:
       git fetch origin && git tag v$version origin/main && git push origin v$version
     The tag starts .github/workflows/release.yml.
EOF
}

# Fills the empty Unreleased section from the commits since the last tag.
draft() {
  command -v git-cliff >/dev/null || die "git-cliff is missing: run in the dev shell (nix develop)"
  local body
  body=$(git-cliff --unreleased --strip all 2>/dev/null | trim)
  has_text "$body" ||
    die "no feat, fix or perf commits since the last tag: write Unreleased in CHANGELOG.md by hand"
  # Through the environment: awk -v would expand backslashes in commit titles.
  BODY=$body awk '
    !done && /^## \[Unreleased\]/ { print; print ""; print ENVIRON["BODY"]; done = 1; skip = 1; next }
    # The empty lines of the empty section; the draft brings its own.
    skip && /^[[:space:]]*$/ { next }
    skip { print ""; skip = 0 }
    { print }
  ' CHANGELOG.md >CHANGELOG.md.tmp
  mv CHANGELOG.md.tmp CHANGELOG.md
  cat <<EOF
Wrote a draft of the release notes under Unreleased in CHANGELOG.md from the commit titles.
Rewrite it for users: merge related lines, drop what they do not notice. Then run the same
command again to cut the release.
EOF
}

verify() {
  local tag=$1 version
  version=$(pubspec_version)
  [[ $tag == "v$version" ]] || die "tag $tag does not match pubspec.yaml version $version"
  [[ $version =~ $VERSION_PATTERN ]] || die "pubspec.yaml version $version is not a release version"
  notes "$version" >/dev/null
  echo "$version"
}

[[ $# -eq 2 ]] || usage
case $1 in
  prepare) prepare "$2" ;;
  verify) verify "$2" ;;
  notes) notes "$2" ;;
  *) usage ;;
esac
