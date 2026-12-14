#!/usr/bin/env bash
# Release steps shared by `make release` and .github/workflows/release.yml;
# the process is described in docs/development.md#releases.
#
# Every app of the family is released on its own: its version in apps/<app>/pubspec.yaml, its
# notes in apps/<app>/CHANGELOG.md, its tags <app>-v<version>.
set -euo pipefail

cd "$(dirname "$0")/.."

# Released versions only: a stable one, or an alpha or beta numbered from 1.
readonly VERSION_PATTERN='^[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta)\.[1-9][0-9]*)?$'

usage() {
  cat >&2 <<'EOF'
tool/release.sh prepare <app> <version>  with Unreleased in apps/<app>/CHANGELOG.md empty: write
                                         a draft there from the app's commits since its last
                                         tag (git-cliff) and stop; otherwise move Unreleased to
                                         <version>, set it in apps/<app>/pubspec.yaml with the
                                         next build number, commit
tool/release.sh verify <tag>             fail unless <tag> is <app>-v<the app's pubspec version>
                                         and the app's CHANGELOG.md has notes for it; print
                                         "<app> <version>"
tool/release.sh notes <app> <version>    print the notes of <version> from the app's CHANGELOG.md
EOF
  exit 2
}

die() {
  echo "release: $*" >&2
  exit 1
}

# Sets APP, PUBSPEC and CHANGELOG for the app named $1.
use_app() {
  [[ $1 =~ ^[a-z][a-z0-9_]*$ && -f apps/$1/pubspec.yaml ]] || die "'$1' is not an app under apps/"
  APP=$1
  PUBSPEC=apps/$APP/pubspec.yaml
  CHANGELOG=apps/$APP/CHANGELOG.md
  [[ -f $CHANGELOG ]] || die "$CHANGELOG is missing"
}

tag_of() {
  echo "$APP-v$1"
}

# The tags git-cliff counts the app's releases from. Rosebase's first release was tagged
# v0.1.0-alpha.1, before the apps had tags of their own.
tag_pattern() {
  case $APP in
    rosebase) echo '^(rosebase-)?v[0-9]' ;;
    *) echo "^$APP-v[0-9]" ;;
  esac
}

# The `version:` line of the app's pubspec.yaml, without the build number.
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
  ' "$CHANGELOG"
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
  has_text "$body" || die "$CHANGELOG has no notes for $version"
  trim <<<"$body"
}

prepare() {
  local version=$1 tag
  tag=$(tag_of "$version")
  [[ $version =~ $VERSION_PATTERN ]] ||
    die "'$version' is not a release version: 1.2.0, 1.2.0-beta.1 or 1.2.0-alpha.3"
  # The draft is edited between the two runs: the changelog may differ from HEAD.
  [[ -z $(git status --porcelain -- . ":!$CHANGELOG") ]] ||
    die "the working tree has changes besides $CHANGELOG; commit or stash them"
  git rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "tag $tag exists"
  has_text "$(section "$version")" && die "$CHANGELOG already has a section for $version"
  if ! has_text "$(section Unreleased)"; then
    draft
    return
  fi

  local build
  build=$(pubspec_build)
  [[ -n $build ]] || die "$PUBSPEC has no build number (version: x.y.z+N)"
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
  ' "$CHANGELOG" >"$CHANGELOG.tmp"
  mv "$CHANGELOG.tmp" "$CHANGELOG"
  sed -i "s/^version: .*/version: $version+$build/" "$PUBSPEC"
  release_database

  git add "$CHANGELOG" "$PUBSPEC"
  git commit -q -m "chore(release): $APP $version"
  cat <<EOF
Committed chore(release): $APP $version (build $build).

Next:
  1. Push and merge alpha into main through a pull request, then make sync-alpha.
  2. Tag the merged commit on main:
       git fetch origin && git tag $tag origin/main && git push origin $tag
     The tag starts .github/workflows/release.yml.
EOF
}

# Where an app keeps the database of each of its releases, which its tests open
# (docs/development.md#release-databases).
readonly RELEASE_DATABASES=test/storage/release_databases

# Writes this release's app database with the app's own code, for an app that keeps them.
release_database() {
  local writer=test/storage/release_database_writer_test.dart
  [[ -f apps/$APP/$writer ]] || return 0
  (cd "apps/$APP" && ROSEBASE_RELEASE_DB=$PWD/$RELEASE_DATABASES \
    flutter test --dart-define-from-file=config/build.json "$writer" >/dev/null) ||
    die "writing the release database failed: run apps/$APP/$writer"
  git add "apps/$APP/$RELEASE_DATABASES"
}

# Fills the empty Unreleased section from the app's commits since its last tag: those that
# changed the app or a shared package, which every app ships.
draft() {
  command -v git-cliff >/dev/null || die "git-cliff is missing: run in the dev shell (nix develop)"
  local body
  body=$(git-cliff --unreleased --strip all \
    --tag-pattern "$(tag_pattern)" \
    --include-path "apps/$APP/**" \
    --include-path 'packages/**' 2>/dev/null | trim)
  has_text "$body" ||
    die "no feat, fix or perf commits of $APP since its last tag: write Unreleased in $CHANGELOG by hand"
  # Through the environment: awk -v would expand backslashes in commit titles.
  BODY=$body awk '
    !done && /^## \[Unreleased\]/ { print; print ""; print ENVIRON["BODY"]; done = 1; skip = 1; next }
    # The empty lines of the empty section; the draft brings its own.
    skip && /^[[:space:]]*$/ { next }
    skip { print ""; skip = 0 }
    { print }
  ' "$CHANGELOG" >"$CHANGELOG.tmp"
  mv "$CHANGELOG.tmp" "$CHANGELOG"
  cat <<EOF
Wrote a draft of the release notes under Unreleased in $CHANGELOG from the commit titles.
Rewrite it for users: merge related lines, drop what they do not notice. Then run the same
command again to cut the release.
EOF
}

verify() {
  local tag=$1 version
  [[ $tag =~ ^([a-z][a-z0-9_]*)-v(.+)$ ]] || die "tag $tag is not <app>-v<version>"
  use_app "${BASH_REMATCH[1]}"
  version=$(pubspec_version)
  [[ $tag == "$(tag_of "$version")" ]] || die "tag $tag does not match $PUBSPEC version $version"
  [[ $version =~ $VERSION_PATTERN ]] || die "$PUBSPEC version $version is not a release version"
  notes "$version" >/dev/null
  echo "$APP $version"
}

case ${1:-} in
  prepare)
    [[ $# -eq 3 ]] || usage
    use_app "$2"
    prepare "$3"
    ;;
  verify)
    [[ $# -eq 2 ]] || usage
    verify "$2"
    ;;
  notes)
    [[ $# -eq 3 ]] || usage
    use_app "$2"
    notes "$3"
    ;;
  *) usage ;;
esac
